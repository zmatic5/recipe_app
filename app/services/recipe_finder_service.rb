class RecipeFinderService
  DB_CANDIDATE_LIMIT = 1000
  FINAL_RESULT_LIMIT = 100

  attr_reader :final_query_terms, :final_exclude_terms

  def initialize(query_terms, exclude_terms: [], category: nil)
    @query_terms = Array(query_terms)
    @exclude_terms = Array(exclude_terms)
    @category = category
  end

  def call
    return [] if @query_terms.empty? && @exclude_terms.empty? && @category.blank?

    included_ingredients = IngredientMatcher.new(@query_terms).call
    excluded_ingredients = IngredientMatcher.new(@exclude_terms).call
    search_query = SearchQuery.new(included_ingredients, excluded_ingredients)

    @final_query_terms = search_query.included_ingredients.map(&:name).uniq
    @final_exclude_terms = search_query.excluded_ingredients.map(&:name).uniq

    return [] if @query_terms.any? && search_query.pantry_ids.empty?

    recipe_scope = Recipe.all
    recipe_scope = recipe_scope.where(category: @category) if @category.present?

    if search_query.exclude_ids.any?
      recipes_to_exclude = Recipe.joins(:ingredients).where(ingredients: { id: search_query.exclude_ids.to_a })
      recipe_scope = recipe_scope.where.not(id: recipes_to_exclude)
    end

    if search_query.pantry_ids.any?
      ranked_recipe_ids = RecipeIngredient
                            .where(recipe_id: recipe_scope.select(:id))
                            .where(ingredient_id: search_query.pantry_ids)
                            .group(:recipe_id)
                            .select("recipe_id, COUNT(ingredient_id) as match_count")
                            .order("COUNT(ingredient_id) DESC")
                            .limit(DB_CANDIDATE_LIMIT)
                            .pluck(:recipe_id)

      candidate_recipes = Recipe.where(id: ranked_recipe_ids)
                                .in_order_of(:id, ranked_recipe_ids)
                                .preload(recipe_ingredients: :ingredient)
    else
      candidate_recipes = recipe_scope.order(created_at: :desc)
                                      .limit(DB_CANDIDATE_LIMIT)
                                      .preload(recipe_ingredients: :ingredient)
    end

    return [] if candidate_recipes.empty?

    scored_recipes = score_and_enrich(candidate_recipes, search_query)
    sorted_recipes = sort_by_least_missing(scored_recipes)
    sorted_recipes.first(FINAL_RESULT_LIMIT)
  end

  private

  def score_and_enrich(recipes, search_query)
    available_ingredient_ids = search_query.pantry_ids.to_set

    recipes.map do |recipe|
      recipe_ingredients_map = recipe.recipe_ingredients.map { |ri| [ ri.ingredient_id, ri.ingredient.name ] }.to_h
      recipe_ingredient_ids = recipe_ingredients_map.keys.to_set

      matched_ids = recipe_ingredient_ids & available_ingredient_ids
      missing_ids = recipe_ingredient_ids - available_ingredient_ids

      {
        recipe: recipe,
        match_count: matched_ids.size,
        missing_count: missing_ids.size,
        matched_ingredients: matched_ids.map { |id| recipe_ingredients_map[id] }.sort,
        missing_ingredients: missing_ids.map { |id| recipe_ingredients_map[id] }.sort,
        missing_ingredient_ids: missing_ids.to_a
      }
    end
  end

  def sort_by_least_missing(scored_recipes)
    scored_recipes.sort_by do |sr|
      [ sr[:missing_count], -sr[:match_count], -sr[:recipe].ratings.to_f ]
    end
  end
end
