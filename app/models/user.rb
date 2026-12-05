class User < ApplicationRecord
  # password / password_confirmation を受け取り、bcrypt でハッシュ化して password_digest に保存する
  has_secure_password

  has_many :posts, dependent: :nullify
  has_many :replies, dependent: :nullify
  has_many :likes, dependent: :destroy
  has_many :notifications, foreign_key: :recipient_id, inverse_of: :recipient, dependent: :destroy

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, length: { maximum: 20 }, uniqueness: { case_sensitive: false }
  validates :password, length: { minimum: 8 }, allow_nil: true

  def liked?(likeable)
    liked_keys.include?([ likeable.class.name, likeable.id ])
  end

  private
    # 自分のいいねを1回だけまとめて読み込む（カードごとにSQLを発行しないため）
    def liked_keys
      @liked_keys ||= likes.pluck(:likeable_type, :likeable_id).to_set
    end
end
