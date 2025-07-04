require 'rails_helper'

RSpec.describe RecipesController, type: :request do
  describe "GET /recipes/:id" do
    let!(:ingredient) { create(:ingredient, name: "Salt") }
    let!(:recipe) do
      create(:recipe, category: "dessert").tap do |r|
        create(:recipe_ingredient, recipe: r, ingredient: ingredient)
      end
    end

    it "renders show with matched ingredients" do
      allow(IngredientMatcher).to receive(:new).and_return(double(call: [ ingredient ]))
      get recipe_path(recipe.id), params: { query: "salt" }
      expect(response).to be_successful
      expect(assigns(:have_ingredients).map(&:ingredient)).to include(ingredient)
    end
  end
end
