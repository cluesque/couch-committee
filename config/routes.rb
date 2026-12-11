Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  resource :session, only: %i[ new destroy ]
  # google_sign_in's proceed_to target: it redirects here (a GET) once Google has answered.
  get "session/google", to: "sessions#create", as: :google_session
  # Sign in as any email, without Google. Development and test only (config.x.dev_sign_in).
  resource :dev_session, only: :create

  resource :welcome, only: %i[ show update ]
  resources :viewings, only: :index
  # "My services": the streaming and rental services I use.
  resource :services, only: %i[ show update ]

  resources :lists, only: %i[ index show new create edit update destroy ] do
    scope module: :lists do
      resources :memberships, only: %i[ create destroy ]
      resource :restoration, only: :create
      resources :tags, only: %i[ edit update destroy ]
      resource :history, only: :show
      resources :list_entries, only: %i[ show new create ] do
        patch :reorder, on: :collection
        get :seasons, on: :collection
        get :preview, on: :collection
        scope module: :list_entries do
          resources :viewings, only: %i[ new create destroy ]
          resource :cancellation, only: %i[ new create ]
          resource :recommendation, only: %i[ edit update ]
          resource :tags, only: %i[ edit update ]
          resource :perennial, only: %i[ create destroy ]
        end
      end
    end
  end

  resources :titles, only: %i[ index show ] do
    scope module: :titles do
      resource :refresh, only: :create
      resource :tmdb_link, only: %i[ new create ]
      resource :watch_providers, only: :show
    end
  end

  root "lists#index"
end
