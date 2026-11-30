Rails.application.routes.draw do
  resources :posts
  resource :session
  namespace :admin do
    resources :users
  end
  scope module: "api" do
    get "status", to: "status#show"
  end
end
