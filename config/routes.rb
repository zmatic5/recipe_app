Rails.application.routes.draw do
  root "searches#show"

  get "search", to: "searches#show"

  get "ingredients/autocomplete", to: "ingredients#autocomplete"

  # The route for showing a single recipe page
  resources :recipes, only: [ :show ]

  # Standard Rails health check route
  get "up" => "rails/health#show", as: :rails_health_check
end
