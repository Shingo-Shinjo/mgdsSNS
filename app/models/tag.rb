class Tag < ApplicationRecord
  has_many :taggings, dependent: :destroy
  has_many :posts, through: :taggings

  MAX_LENGTH = 50

  # 「#」か「＃」の直後の、文字・数字・アンダースコアの並びをタグとみなす。
  # 「今日は#雑談」のように日本語の直後でもタグになる。
  # 直前が半角英数字や「/」「&」のとき（URL の #anchor、abc#def、&#123; など）はタグにしない
  HASHTAG = /(?<![A-Za-z0-9_\/&#＃])[#＃]([\p{L}\p{N}_]+)/

  validates :name, presence: true, length: { maximum: MAX_LENGTH }, uniqueness: true

  # 表記ゆれをそろえる：全角英数→半角（NFKC）、大文字→小文字
  def self.normalize(name)
    name.to_s.unicode_normalize(:nfkc).downcase.strip
  end

  # タグとして有効か（数字だけのもの・長すぎるものは除く）
  def self.valid_name?(name)
    name.present? && name.length <= MAX_LENGTH && !name.match?(/\A\p{N}+\z/)
  end

  # 文章からタグ名の一覧を取り出す（正規化・重複除去済み）
  def self.extract(text)
    text.to_s.scan(HASHTAG).flatten.map { |raw| normalize(raw) }.select { |name| valid_name?(name) }.uniq
  end
end
