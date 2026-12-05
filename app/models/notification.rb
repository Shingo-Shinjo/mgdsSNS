class Notification < ApplicationRecord
  belongs_to :recipient, class_name: "User"
  belongs_to :notifiable, polymorphic: true # Like または Reply

  scope :unread, -> { where(read_at: nil) }
  scope :newest_first, -> { order(created_at: :desc) }

  def message
    case notifiable
    when Reply
      "あなたのスレッドに返信がありました"
    when Like
      notifiable.likeable.is_a?(Post) ? "あなたのスレッドにいいねされました" : "あなたの返信にいいねされました"
    end
  end

  # 通知に関係するスレッドと、その中の該当箇所
  def target_post
    case notifiable
    when Reply then notifiable.post
    when Like
      likeable = notifiable.likeable
      likeable.is_a?(Post) ? likeable : likeable.post
    end
  end

  def target_anchor
    case notifiable
    when Reply then ActionView::RecordIdentifier.dom_id(notifiable)
    when Like then ActionView::RecordIdentifier.dom_id(notifiable.likeable)
    end
  end

  def excerpt
    source = notifiable.is_a?(Reply) ? notifiable : notifiable.likeable
    source.body.to_s.truncate(60)
  end

  def unread?
    read_at.nil?
  end
end
