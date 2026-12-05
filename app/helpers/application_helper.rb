module ApplicationHelper
  # 線で描くシンプルなアイコン（24x24）。gem を増やさずに SVG を直接出す
  ICONS = {
    home:   [ "M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z" ],
    bell:   [ "M18 8a6 6 0 1 0-12 0c0 7-3 9-3 9h18s-3-2-3-9", "M13.73 21a2 2 0 0 1-3.46 0" ],
    pencil: [ "M12 20h9", "M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4z" ],
    heart:  [ "M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78L12 21.23l8.84-8.84a5.5 5.5 0 0 0 0-7.78z" ],
    reply:  [ "M21 11.5a8.4 8.4 0 0 1-9 8.4 8.5 8.5 0 0 1-3.8-.9L3 21l1.9-5.7a8.4 8.4 0 0 1-.9-3.8A8.5 8.5 0 0 1 12.5 3 8.4 8.4 0 0 1 21 11.5z" ],
    user:   [ "M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2", "M12 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8z" ],
    logout: [ "M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4", "M16 17l5-5-5-5", "M21 12H9" ],
    trend:  [ "M23 6l-9.5 9.5-5-5L1 18", "M17 6h6v6" ],
    search: [ "M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14z", "M21 21l-4.35-4.35" ]
  }.freeze

  # 今いるページで塗りつぶして見せるアイコン（虫めがね等は線のままの方が見やすい）
  FILLABLE_ICONS = %i[ home bell user ].freeze

  def icon(name, size: 24, filled: false)
    paths = ICONS.fetch(name).map { |d| tag.path(d: d) }
    tag.svg(safe_join(paths),
            viewBox: "0 0 24 24", width: size, height: size,
            fill: filled ? "currentColor" : "none", stroke: "currentColor",
            "stroke-width": 2, "stroke-linecap": "round", "stroke-linejoin": "round",
            class: "icon", "aria-hidden": true)
  end

  # 左ツールバーの1項目。今いるページなら強調する
  def toolbar_link(label, path, icon_name, badge: nil)
    active = current_page?(path)
    link_to path, class: [ "toolbar-link", ("is-active" if active) ], aria: { current: (active ? "page" : nil) } do
      safe_join([
        tag.span(class: "toolbar-icon") do
          safe_join([ icon(icon_name, size: 30, filled: active && FILLABLE_ICONS.include?(icon_name)),
                      (tag.span(badge, class: "badge") if badge.to_i.positive?) ])
        end,
        tag.span(label, class: "toolbar-label")
      ])
    end
  end

  def unread_notifications_count
    logged_in? ? current_user.notifications.unread.count : 0
  end

  # 右サイドバーのトレンド（仮）：直近7日で返信の多いスレッド
  def trending_posts
    Post.recent.popular.limit(5)
  end

  # 本文中の #タグ を検索へのリンクにする。それ以外の部分は HTML エスケープする
  def link_hashtags(text)
    text = text.to_s
    parts = []
    last = 0
    text.to_enum(:scan, Tag::HASHTAG).each do
      match = Regexp.last_match
      name = Tag.normalize(match[1])
      next unless Tag.valid_name?(name)

      parts << text[last...match.begin(0)]
      parts << link_to(match[0], search_path(q: "##{name}"), class: "hashtag")
      last = match.end(0)
    end
    parts << text[last..]
    safe_join(parts)
  end

  # simple_format（改行を段落に）とタグのリンクを両方かける
  def format_post_body(text)
    simple_format(link_hashtags(text), {}, sanitize: false)
  end

  def post_display_title(post)
    post.title.presence || post.body.to_s.truncate(30)
  end
end
