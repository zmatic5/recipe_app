FactoryBot.define do
  factory :recipe do
    sequence(:title) { |n| "Recipe#{n}" }
    ratings { rand(1.0..5.0).round(2) }
  end
end
