class Like < ApplicationRecord
  belongs_to :user
  # Post にも Reply にも付けられる。likes_count を自動で増減する
  belongs_to :likeable, polymorphic: true, counter_cache: true
  has_many :notifications, as: :notifiable, dependent: :destroy

  LIKEABLE_TYPES = %w[ Post Reply ].freeze

  validates :likeable_type, inclusion: { in: LIKEABLE_TYPES }
  # 1人1回まで（DBのユニークインデックスとセットで守る）
  validates :user_id, uniqueness: { scope: [ :likeable_type, :likeable_id ] }

  after_create :notify_likeable_owner

  private
    # いいねされた投稿・返信の持ち主に通知する（自分でいいねした場合も通知する）
    def notify_likeable_owner
      owner = likeable.user
      return if owner.nil? # 未ログインの投稿・返信は通知先がない

      notifications.create!(recipient: owner)
    end
end
