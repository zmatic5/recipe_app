class SearchQuery
  attr_reader :included_ingredients, :excluded_ingredients, :pantry_ids, :exclude_ids

  def initialize(included_ingredients, excluded_ingredients)
    @included_ingredients = Array(included_ingredients)
    @excluded_ingredients = Array(excluded_ingredients)
    @pantry_ids = []
    @exclude_ids = []
    resolve_conflicts
  end

  def ingredient_families
    @included_ingredients.map(&:self_and_descendants)
  end

  private

  def resolve_conflicts
    return if @included_ingredients.empty? && @excluded_ingredients.empty?

    @exclude_ids = @excluded_ingredients.flat_map(&:self_and_descendant_ids).to_set
    include_ids = @included_ingredients.flat_map(&:self_and_descendant_ids).to_set

    @pantry_ids = (include_ids - @exclude_ids).to_a
    @included_ingredients.reject! { |ing| @exclude_ids.include?(ing.id) }
  end
end
