# 検索ボックスの入力を「ワード」と「#タグ」に分けて、スレッド（最初の投稿）を探す。
#   "猫"          → タイトルか本文に「猫」を含むスレッド
#   "#雑談"       → タグ「雑談」が付いたスレッド
#   "#雑談 猫 犬" → すべての条件を満たすスレッド（AND）
# 返信の中身は検索しない。
class PostSearch
  MAX_RESULTS = 100

  attr_reader :query, :words, :tags

  def initialize(query)
    # 全角スペース・全角＃も区切りやタグとして扱えるように NFKC で正規化してから分ける
    @query = query.to_s.strip
    tokens = @query.unicode_normalize(:nfkc).split(/\s+/).reject(&:blank?)
    tag_tokens, @words = tokens.partition { |token| token.start_with?("#") && token.length > 1 }
    @tags = tag_tokens.map { |token| Tag.normalize(token.delete_prefix("#")) }.uniq
  end

  def blank?
    words.empty? && tags.empty?
  end

  def tag_only?
    words.empty? && tags.size == 1
  end

  def results
    return Post.none if blank?

    scope = Post.all
    tags.each do |name|
      scope = scope.where(id: Tagging.joins(:tag).where(tags: { name: name }).select(:post_id))
    end
    words.each do |word|
      # % や _ をエスケープし、入力はプレースホルダーで渡す（SQLインジェクション対策）
      pattern = "%#{Post.sanitize_sql_like(word)}%"
      scope = scope.where("posts.title LIKE :pattern ESCAPE '\\' OR posts.body LIKE :pattern ESCAPE '\\'", pattern: pattern)
    end
    scope.with_attached_image.order(created_at: :desc).limit(MAX_RESULTS)
  end
end
