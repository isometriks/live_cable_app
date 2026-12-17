Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Devise routes for User authentication
  devise_for :users

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
  get "todo" => "examples#todo"
  get "chat" => "examples#chat"
  get "dialog" => "examples#dialog"
  get "team_builder" => "examples#team_builder"
  get "shop" => "examples#shop"
  get "loading" => "examples#loading"
  get "kanban" => "examples#kanban"
  get "rooms" => "examples#rooms"
  root "examples#index"
end
