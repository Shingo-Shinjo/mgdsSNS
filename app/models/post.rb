class Post < ApplicationRecord
  has_many :replies, dependent: :destroy

  validates :title, length: { maximum: 100 }
  validates :body, presence: true, length: { maximum: 2000 }

  # ホーム用：返信が多い順、同じ数なら新しい順
  scope :popular, -> { order(replies_count: :desc, created_at: :desc) }
end
