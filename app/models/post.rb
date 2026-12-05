class Post < ApplicationRecord
  include Imageable

  belongs_to :user, optional: true # 未ログインの投稿は user なし
  has_many :replies, dependent: :destroy
  has_many :likes, as: :likeable, dependent: :destroy

  validates :title, length: { maximum: 100 }
  validates :body, presence: true, length: { maximum: 2000 }

  # ホーム用：返信が多い順、同じ数なら新しい順
  scope :popular, -> { order(replies_count: :desc, created_at: :desc) }
  # トレンド用（仮）：直近7日のスレッド
  scope :recent, -> { where(created_at: 7.days.ago..) }
end
