require "json"
require "yaml"
require "ingreedy"

class IngredientProcessor
  CUSTOM_SINGULAR = { "asparagus" => "asparagus", "molasses" => "molasses", "pasta" => "pasta" }.freeze
  CANONICAL_INGREDIENT_LIMIT = 500
  CANONICAL_LIST_PATH = Rails.root.join("tmp", "discovered_ingredients.yml")

  def initialize
    @stop_words    = load_yaml("stop_words").values.flatten.to_set
    @aliases       = load_yaml("aliases")
    @known_parents = load_yaml("known_parents")
    @parent_overrides = load_yaml("parent_overrides")
    @match_cache   = {}
  end

  def analyze!
    puts "Analyzing ingredients."
    all_cleaned_names = raw_recipes_data.flat_map { |r| r["ingredients"] }
                                        .map { |raw| parse_raw_string(raw)[:cleaned_name] }
                                        .compact
    top_ingredients = all_cleaned_names.tally
                                       .sort_by { |_, count| -count }
                                       .first(CANONICAL_INGREDIENT_LIMIT)
                                       .map(&:first)
    File.write(CANONICAL_LIST_PATH, top_ingredients.uniq.sort.to_yaml)
    puts "\nAnalysis complete."
  end

  def seed!
    unless File.exist?(CANONICAL_LIST_PATH)
      abort("`#{CANONICAL_LIST_PATH}` not found. Please run `rake data:analyze` first.")
    end

    puts "\nSeeding database."

    discovered_list = YAML.load_file(CANONICAL_LIST_PATH)

    ApplicationRecord.transaction do
      clear_database
      create_all_ingredients_and_hierarchy(discovered_list)
      seed_recipes_with_direct_mapping
    end

    Ingredient.rebuild! if Ingredient.respond_to?(:rebuild!)

    backfill_counter_caches
    print_summary
    puts "\nSeeding complete."
  end

  private

  def clear_database
    [ RecipeIngredient, Recipe, Ingredient ].each(&:delete_all)
  end

  def create_all_ingredients_and_hierarchy(discovered_list)
    ingredient_map = seed_hierarchy_from_yaml(@known_parents)
    create_discovered_ingredients(discovered_list, ingredient_map)
    set_parent_ids
  end

  def seed_hierarchy_from_yaml(data, parent_id = nil, map = {})
    case data
    when Hash
      data.each do |parent_name, children|
        ingredient = Ingredient.create!(name: parent_name.to_s, parent_id: parent_id)
        map[parent_name.to_s] = ingredient
        seed_hierarchy_from_yaml(children, ingredient.id, map)
      end
    when Array
      data.each { |item| seed_hierarchy_from_yaml(item, parent_id, map) }
    when String
      ingredient = Ingredient.create!(name: data, parent_id: parent_id)
      map[data] = ingredient
    end
    map
  end

  def create_discovered_ingredients(discovered_list, ingredient_map)
    new_names = discovered_list.reject { |name| ingredient_map.key?(name) }
    return unless new_names.any?
    records = new_names.map { |name| { name: name, created_at: Time.current, updated_at: Time.current } }
    Ingredient.insert_all(records)
  end

  def set_parent_ids
    all_ingredients = Ingredient.all.index_by(&:name)
    potential_parents = all_ingredients.keys.sort_by(&:length).reverse

    updates = all_ingredients.values.filter_map do |child|
      next if child.parent_id.present?

      parent_name = @parent_overrides[child.name] || potential_parents.find { |p_name| child.name != p_name && child.name.include?(p_name) }

      parent_ingredient = all_ingredients[parent_name]
      parent_ingredient ? { id: child.id, parent_id: parent_ingredient.id } : nil
    end

    Ingredient.upsert_all(updates.compact) if updates.compact.any?
  end

  def seed_recipes_with_direct_mapping
    recipe_ingredients_to_create = []

    raw_recipes_data.each.with_index(1) do |recipe_hash, i|
      recipe_attrs = recipe_hash.slice("title", "cook_time", "prep_time", "ratings", "category", "author")
      recipe = Recipe.create!(recipe_attrs.merge(image_url: recipe_hash["image"]))

      recipe_hash["ingredients"].each do |raw_string|
        parsed_data = parse_raw_string(raw_string)
        cleaned_name = parsed_data[:cleaned_name]
        next if cleaned_name.blank?

        @match_cache[cleaned_name] ||= IngredientMatcher.new([ cleaned_name ]).call.first
        matched_ingredient = @match_cache[cleaned_name]

        next unless matched_ingredient
        recipe_ingredients_to_create << { recipe_id: recipe.id, ingredient_id: matched_ingredient.id, description: raw_string, quantity: parsed_data[:quantity], unit: parsed_data[:unit] }
      end
      print "\r-> Processed #{i}/#{raw_recipes_data.size} recipes"
    end
    unique_records = recipe_ingredients_to_create.uniq { |r| [ r[:recipe_id], r[:ingredient_id] ] }

    RecipeIngredient.insert_all(unique_records) if unique_records.any?
  end

  def parse_raw_string(raw_string)
    parsed = Ingreedy.parse(raw_string) rescue nil
    {
      cleaned_name: clean_text(parsed&.ingredient || raw_string),
      quantity: parsed&.amount,
      unit: parsed&.unit
    }
  end

  def clean_text(text)
    return nil if text.nil?
    words = text.downcase
                .gsub(/®|™|'s/, "")
                .gsub(/\s*\(.*\)\s*/, " ")
                .gsub(/-/, " ")
                .split
                .map { |word| word.gsub(/^[^\w]+|[^\w]+$/, "") }
                .filter { |word| valid_word?(word) }
                .map { |word| singularize_word(word) }
    apply_aliases(words.uniq.join(" ").strip)
  end

  def valid_word?(word)
    !@stop_words.include?(word) && !word.match?(/^(\d|'|")/) && word.length > 1
  end

  def singularize_word(word)
    CUSTOM_SINGULAR[word] || word.singularize
  end

  def apply_aliases(text)
    return nil if text.blank?
    @aliases[text] || text
  end

  def load_yaml(filename)
    path = Rails.root.join("config", "ingredients", "#{filename}.yml")
    File.exist?(path) ? YAML.load_file(path) : {}
  end

  def raw_recipes_data
    @raw_recipes_data ||= JSON.parse(File.read(Rails.root.join("data", "recipes.json")))
  end

  def backfill_counter_caches
    Recipe.find_each { |r| Recipe.reset_counters(r.id, :recipe_ingredients) }
  end

  def print_summary
    puts "\nSummary"
    puts "Recipes: #{Recipe.count}"
    puts "Ingredients: #{Ingredient.count}"
    puts "Connections: #{RecipeIngredient.count}"
  end
end
