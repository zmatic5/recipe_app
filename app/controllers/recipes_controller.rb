class RecipesController < ApplicationController
  def show
    @recipe = Recipe.includes(recipe_ingredients: :ingredient).find(params[:id])

    @search_params = {
      query: params[:query],
      exclude: params[:exclude],
      category: params[:category],
      page: params[:page]
    }

    query_terms = load_terms_from_params(params[:query])

    matched_ingredients = IngredientMatcher.new(query_terms).call
    available_ingredient_ids = matched_ingredients.flat_map(&:self_and_descendant_ids).to_set

    @have_ingredients, @missing_ingredients = @recipe.recipe_ingredients.partition do |ri|
      available_ingredient_ids.include?(ri.ingredient_id)
    end
  end
end
