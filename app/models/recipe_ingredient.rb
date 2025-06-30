class RecipeIngredient < ApplicationRecord
  belongs_to :recipe, counter_cache: :ingredients_count
  belongs_to :ingredient
end
