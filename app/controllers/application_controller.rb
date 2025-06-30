class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  private

  def load_terms_from_params(param)
    return [] if param.blank?
    terms = Array(param).flat_map { |p| p.to_s.split(",") }.map(&:strip).reject(&:blank?)
    if terms.all? { |term| term.match?(/^\d+$/) }
      Ingredient.where(id: terms).pluck(:name)
    else
      terms
    end
  end
end
