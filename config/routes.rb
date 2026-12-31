Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  resources :passwords, only: %i[new create edit update], param: :token
  resource :settings, only: %i[show update]
  resources :api_tokens, only: %i[new create destroy]
  # The page with a new token has this address, and going back to it can't show the token again
  get "api_tokens", to: redirect("/settings")

  root "workouts#index"

  resources :workouts, except: :new do
    scope module: :workouts do
      resource :approval, only: :create
      resource :copy, only: :create
      resource :run, only: %i[show create]
      resource :rest, only: :show
      resource :finish, only: %i[show create]
      resources :items, only: %i[new create]
    end
  end

  resources :items, only: %i[show edit update destroy] do
    scope module: :items do
      resource :swap, only: %i[show update]
      resource :position, only: :update
      resource :rest, only: %i[edit update]
      resource :dissolution, only: :create
      resource :sets, only: %i[create update]
      resource :skip, only: :create
    end
  end

  resources :exercise_sets, only: %i[update destroy] do
    scope module: :exercise_sets do
      resource :log, only: %i[new create update destroy]
      resource :timer, only: :show
      resource :skip, only: :create
    end
  end

  resources :exercises, except: :show

  get "manifest" => "rails/pwa#manifest", :as => :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", :as => :pwa_service_worker

  match "mcp" => "mcp#handle", :via => %i[get post delete]

  namespace :api, defaults: {format: :json} do
    resources :workouts, only: %i[index show create update]
  end

  get "up" => "rails/health#show", :as => :rails_health_check

  mount Lookbook::Engine, at: "/lookbook" if Rails.env.development?
end
