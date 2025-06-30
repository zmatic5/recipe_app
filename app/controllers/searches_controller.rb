class SearchesController < ApplicationController
  def show
    @categories = Recipe.distinct.pluck(:category).compact.sort

    @query_terms = load_terms_from_params(params[:query])
    @exclude_terms = load_terms_from_params(params[:exclude])

    if @query_terms.any? || @exclude_terms.any? || params[:category].present?
      service = RecipeFinderService.new(
        @query_terms,
        exclude_terms: @exclude_terms,
        category: params[:category]
      )
      scored_recipes = service.call

      @scored_recipes = Kaminari.paginate_array(scored_recipes).page(params[:page]).per(9)
      @final_query_terms = service.final_query_terms
      @final_exclude_terms = service.final_exclude_terms
    else
      @pre_search_recipes = Recipe.order(ratings: :desc).limit(6)
    end

    respond_to do |format|
      format.html
      format.turbo_stream do
        render turbo_stream: turbo_stream.update("results", partial: "searches/results")
      end
    end
  end
end
