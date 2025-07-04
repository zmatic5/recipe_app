FactoryBot.define do
  factory :recipe_ingredient do
    recipe
    ingredient
    description { "1 cup" }
  end
end
