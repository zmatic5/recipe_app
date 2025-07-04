require 'rails_helper'

RSpec.describe IngredientMatcher do
  describe "#call" do
    let!(:ingredient) { create(:ingredient, name: "Salt") }

    it "returns exact match for given term" do
      matcher = described_class.new([ "Salt" ])
      result = matcher.call
      expect(result.map(&:name)).to include("Salt")
    end

    it "returns similar match with lowered threshold" do
      matcher = described_class.new([ "slt" ], threshold: 0.1)
      result = matcher.call
      expect(result.map(&:name)).to include("Salt")
    end

    it "returns empty when no matches" do
      matcher = described_class.new([ "xyz" ])
      result = matcher.call
      expect(result).to be_empty
    end

    it "returns empty when initialized with blank terms" do
      matcher = described_class.new([ " " ])
      result = matcher.call
      expect(result).to eq([])
    end
  end
end
