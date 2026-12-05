class Like < ApplicationRecord
  belongs_to :user
  # Post にも Reply にも付けられる。likes_count を自動で増減する
  belongs_to :likeable, polymorphic: true, counter_cache: true
  has_many :notifications, as: :notifiable, dependent: :destroy

  LIKEABLE_TYPES = %w[ Post Reply ].freeze

  validates :likeable_type, inclusion: { in: LIKEABLE_TYPES }
  # 1人1回まで（DBのユニークインデックスとセットで守る）
  validates :user_id, uniqueness: { scope: [ :likeable_type, :likeable_id ] }

  validate :cannot_like_own_content

  after_create :notify_likeable_owner

  # 自分の投稿・返信かどうか（ボタンを押せない表示にするのにも使う）
  def self.own_content?(user, likeable)
    user.present? && likeable.user_id.present? && likeable.user_id == user.id
  end

  private
    def cannot_like_own_content
      errors.add(:base, :own_content) if likeable && self.class.own_content?(user, likeable)
    end

    # いいねされた投稿・返信の持ち主に通知する
    def notify_likeable_owner
      owner = likeable.user
      return if owner.nil? # 未ログインの投稿・返信は通知先がない

      notifications.create!(recipient: owner)
    end
end
