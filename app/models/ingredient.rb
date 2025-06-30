class Ingredient < ApplicationRecord
  has_closure_tree

  belongs_to :parent, class_name: "Ingredient", optional: true
  has_many :children, class_name: "Ingredient", foreign_key: "parent_id", dependent: :destroy

  has_many :recipe_ingredients, dependent: :destroy
  has_many :recipes, through: :recipe_ingredients

  validates :name, presence: true, uniqueness: true
end
