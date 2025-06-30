# app/controllers/ingredients_controller.rb
class IngredientsController < ApplicationController
  def autocomplete
    query = params[:q].to_s.strip.downcase
    return render json: [] if query.blank?

    conflicting_ids_to_filter = find_conflicting_ids
    ingredients_query = Ingredient.where("LOWER(name) LIKE ?", "%#{query}%")
    ingredients_query = ingredients_query.where.not(id: conflicting_ids_to_filter) if conflicting_ids_to_filter.any?

    ingredients = ingredients_query.limit(100)
    ranked = rank_ingredients(ingredients, query)

    render json: ranked.first(15).map { |i| { id: i.id, name: i.name } }
  end

  private

  def find_conflicting_ids
    other_box_ids = Array(params[:other_box_ids]).reject(&:blank?)
    return [] if other_box_ids.empty?

    other_box_ingredients = Ingredient.where(id: other_box_ids)

    other_box_ingredients.flat_map do |ing|
      ing.self_and_ancestors_ids + ing.self_and_descendants_ids
    end.uniq
  end

  def rank_ingredients(ingredients, query)
    ingredients.uniq.sort_by do |i|
      name = i.name.downcase
      index = name.index(query)
      [
        i.parent_id.nil? ? 0 : 1,
        index == 0 ? 0 : (index || 999),
        name.length
      ]
    end
  end
end
