Rails.application.routes.draw do
  root 'posts#index'
  get 'up', to: proc { [200, { 'content-type' => 'text/plain' }, ['OK']] }
  resources :posts, only: [:index, :show]
  resources :seasons, only: [:show]
  resources :subscriptions, only: [:show, :update, :destroy], param: :token
  post 'subscriptions/:token', to: 'subscriptions#destroy'
  resources :csp_reports, only: [:create]

  namespace :api do
    resources :posts, only: [:index, :create]
    resources :drafting_failures, only: [:create]
    resource :league, only: [:show, :update]
  end

  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?
end
