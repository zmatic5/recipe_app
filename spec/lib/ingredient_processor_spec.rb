require 'rails_helper'

RSpec.describe IngredientProcessor do
  subject(:processor) { described_class.new }

  describe "#analyze!" do
    let(:fake_recipe_data) do
      [
        {
          "title" => "Test Recipe",
          "cook_time" => 10,
          "prep_time" => 5,
          "ingredients" => [
            "1 cup sugar",
            "2 tbsp flour",
            "½ teaspoon salt"
          ],
          "ratings" => 5.0,
          "category" => "Dessert",
          "author" => "chef",
          "image" => "https://example.com/image.jpg"
        }
      ]
    end

    before do
      allow(processor).to receive(:raw_recipes_data).and_return(fake_recipe_data)
      allow(processor).to receive(:load_yaml).and_return({})
      allow(File).to receive(:write)
    end

    it "analyzes ingredients without error" do
      expect { processor.analyze! }.not_to raise_error
    end
  end

  describe "#clean_text" do
    it "strips symbols, lowercases, and singularizes" do
      raw = "Fresh Tomatoes® (chopped)"
      cleaned = processor.send(:clean_text, raw)
      expect(cleaned).to include("tomato")
    end

    it "applies aliases from config" do
      allow(processor).to receive(:load_yaml).and_return({ "bell pepper" => "capsicum" })
      result = processor.send(:apply_aliases, "bell pepper")
      expect(result).to eq("capsicum")
    end
  end

  describe "#parse_raw_string" do
    it "parses a quantity and unit from raw ingredient" do
      parsed = processor.send(:parse_raw_string, "1 cup sugar")
      expect(parsed[:quantity]).to eq(1)
      expect(parsed[:unit]).to eq(:cup)
      expect(parsed[:cleaned_name]).to include("sugar")
    end
  end
end
