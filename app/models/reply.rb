class Reply < ApplicationRecord
  include Imageable
  include PostingInterval

  posting_interval 10.seconds # 返信は10秒に1件まで

  # counter_cache: 返信の作成・削除時に posts.replies_count を自動で増減する
  belongs_to :post, counter_cache: true
  belongs_to :user, optional: true # 未ログインの返信は user なし
  has_many :likes, as: :likeable, dependent: :destroy
  has_many :notifications, as: :notifiable, dependent: :destroy

  validates :body, presence: true, length: { maximum: 1000 }

  after_create :notify_thread_owner

  private
    # スレッドを立てた人に「返信が来た」と通知する（自分のスレッドへの自分の返信は通知しない）
    def notify_thread_owner
      owner = post.user
      return if owner.nil? || owner == user # 通知先がない、または自分自身

      notifications.create!(recipient: owner)
    end
end
