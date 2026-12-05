class Post < ApplicationRecord
  include Imageable
  include PostingInterval

  posting_interval 1.minute # スレッドは1分に1本まで

  belongs_to :user, optional: true # 未ログインの投稿は user なし
  has_many :replies, dependent: :destroy
  has_many :likes, as: :likeable, dependent: :destroy
  has_many :taggings, dependent: :destroy
  has_many :tags, through: :taggings

  validates :title, length: { maximum: 100 }
  validates :body, presence: true, length: { maximum: 2000 }

  # タイトルか本文が変わったら、#タグ を取り出して付け直す
  after_save :refresh_tags!, if: -> { saved_change_to_title? || saved_change_to_body? }

  # ホーム用：返信が多い順、同じ数なら新しい順
  scope :popular, -> { order(replies_count: :desc, created_at: :desc) }
  # トレンド用（仮）：直近7日のスレッド
  scope :recent, -> { where(created_at: 7.days.ago..) }

  def refresh_tags!
    names = Tag.extract("#{title}\n#{body}")
    # 既存のタグはそのまま使う。新しいタグがほぼ同時に作られた場合は、ユニーク制約を使って1つにまとめる
    self.tags = names.map { |name| Tag.find_by(name: name) || Tag.create_or_find_by!(name: name) }
  end
end
