Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  scope "/api" do
    resources :users, only: [:create] # sign up
    resource :session, only: [:show, :create, :destroy] # who's logged in, log in, log out
    resources :base_items, only: [:index]
    post "generate", to: "generate#create"
    resources :folders, only: [:index, :create, :update, :destroy] do
      resources :items, only: [:index, :create]
    end
    resources :items, only: [:update, :destroy] # edit and delete a saved item by its own id
  end

  get "*path", to: "frontend#index",
      constraints: ->(req) { !req.path.start_with?("/api") && req.format.html? }
end
