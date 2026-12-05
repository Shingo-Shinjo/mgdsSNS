class NotificationsController < ApplicationController
  before_action :require_login

  # GET /notifications
  def index
    @notifications = current_user.notifications.newest_first.includes(:notifiable).limit(50)
    # 今回はじめて見る通知を強調表示するために覚えておき、そのあと既読にする
    @unread_ids = current_user.notifications.unread.pluck(:id)
    current_user.notifications.unread.update_all(read_at: Time.current)
  end
end
