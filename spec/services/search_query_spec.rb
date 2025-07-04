require 'rails_helper'

RSpec.describe SearchQuery do
  describe "#resolve_conflicts" do
    it "excludes ingredients that are also in exclude list" do
      parent = create(:ingredient, name: "Spices")
      child = create(:ingredient, name: "Cinnamon", parent: parent)

      query = described_class.new([ parent ], [ child ])

      expect(query.pantry_ids).not_to include(child.id)
      expect(query.included_ingredients).not_to include(child)
    end
  end
end
