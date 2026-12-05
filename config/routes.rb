Rails.application.routes.draw do
  root "posts#index"

  # 編集はなし。削除は運営のみ（コントローラーで確認）
  resources :posts, only: %i[ index show new create destroy ] do
    resources :replies, only: %i[ create ]
    resource :like, only: %i[ create destroy ]
  end
  resources :replies, only: %i[ destroy ] do
    resource :like, only: %i[ create destroy ]
  end

  # ユーザー登録・ログイン
  get "signup" => "users#new", as: :signup
  resources :users, only: %i[ create ]
  get "login" => "sessions#new", as: :new_session
  resource :session, only: %i[ create destroy ]

  resources :notifications, only: %i[ index ]

  # 検索（ワード・#タグ）
  get "search" => "searches#show", as: :search

  # ログイン中のユーザー自身のページ
  namespace :my do
    resources :posts, only: %i[ index ]
  end

  # 利用規約・プライバシーポリシー
  get "terms" => "pages#terms", as: :terms
  get "privacy" => "pages#privacy", as: :privacy

  # お問い合わせ
  get "contact" => "inquiries#new", as: :new_inquiry
  post "contact" => "inquiries#create", as: :inquiries

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
