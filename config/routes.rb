Rails.application.routes.draw do
  root "posts#index"

  # 編集・削除はいったん無効。一覧・詳細（スレッド）・新規投稿だけ
  resources :posts, only: %i[ index show new create ] do
    resources :replies, only: %i[ create ]
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
