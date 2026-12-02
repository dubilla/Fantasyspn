Rails.application.routes.draw do
  root 'posts#index'
  get 'up', to: proc { [200, { 'Content-Type' => 'text/plain' }, ['OK']] }
  resources :posts, only: [:index, :show]
  resources :seasons, only: [:show]

  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?
end
