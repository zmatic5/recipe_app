require "rails_helper"

RSpec.describe IngredientsController, type: :request do
  describe "GET /autocomplete" do
    it "returns matching ingredients" do
      create(:ingredient, name: "Tomato")
      get "/ingredients/autocomplete", params: { q: "toma" }
      expect(response).to be_successful
      json = JSON.parse(response.body)
      expect(json.first["name"]).to eq("Tomato")
    end

    it "returns empty for blank query" do
      get "/ingredients/autocomplete", params: { q: "" }
      expect(JSON.parse(response.body)).to eq([])
    end

    it "excludes conflicting ingredients" do
      parent = create(:ingredient, name: "Vegetable")
      child = create(:ingredient, name: - "Tomato", parent: parent)

      parent.define_singleton_method(:self_and_ancestors_ids) { [] }
      parent.define_singleton_method(:self_and_descendants_ids) { [] }

      allow(parent).to receive(:self_and_ancestors_ids).and_return([ parent.id ])
      allow(parent).to receive(:self_and_descendants_ids).and_return([ parent.id, child.id ])
      allow(Ingredient).to receive(:where).and_call_original
      allow(Ingredient).to receive(:where).with(id: [ parent.id.to_s ]).and_return([ parent ])

      get "/ingredients/autocomplete", params: {
        q: "toma",
        other_box_ids: [ parent.id.to_s ]
      }

      json = JSON.parse(response.body)
      expect(json).to be_empty
    end
  end
end
