FactoryBot.define do
  factory :ingredient do
    sequence(:name) { |n| "Ingredient#{n}" }
    parent { nil }
  end
end
