require "rails_helper"

RSpec.describe RecipeFinderService do
  describe "#call" do
    it "returns ranked recipes" do
      ingredient = create(:ingredient, name: "Salt")
      recipe = create(:recipe, category: "Main")
      create(:recipe_ingredient, recipe: recipe, ingredient: ingredient)

      include_matcher = instance_double(IngredientMatcher, call: [ ingredient ])
      exclude_matcher = instance_double(IngredientMatcher, call: [])

      allow(IngredientMatcher).to receive(:new).with([ "Salt" ]).and_return(include_matcher)
      allow(IngredientMatcher).to receive(:new).with([]).and_return(exclude_matcher)

      results = described_class.new([ "Salt" ]).call

      expect(results.map { |r| r[:recipe] }).to include(recipe)
    end
  end
end
