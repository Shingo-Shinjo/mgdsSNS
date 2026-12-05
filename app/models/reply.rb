class Reply < ApplicationRecord
  # counter_cache: 返信の作成・削除時に posts.replies_count を自動で増減する
  belongs_to :post, counter_cache: true

  validates :body, presence: true, length: { maximum: 1000 }
end
