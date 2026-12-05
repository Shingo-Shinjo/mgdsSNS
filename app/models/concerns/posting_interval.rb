# 連投防止：同じ人が続けて投稿するときに、決まった時間をあけさせる。
# ログイン中ならユーザーごと、未ログインなら IP アドレスごとに、直近の投稿があるかを DB で調べる。
#
#   class Post < ApplicationRecord
#     include PostingInterval
#     posting_interval 1.minute
#   end
module PostingInterval
  extend ActiveSupport::Concern

  included do
    class_attribute :min_posting_interval, instance_writer: false
    validate :posting_interval_respected, on: :create
  end

  class_methods do
    def posting_interval(duration)
      self.min_posting_interval = duration
    end
  end

  private
    def posting_interval_respected
      return if min_posting_interval.nil?

      scope =
        if user_id.present?
          self.class.where(user_id: user_id)
        elsif ip_address.present?
          self.class.where(ip_address: ip_address)
        end
      return if scope.nil? # 投稿者が分からない場合（コンソールからの作成など）はチェックしない

      if scope.where(created_at: min_posting_interval.ago..).exists?
        errors.add(:base, :posting_too_fast, interval: interval_label)
      end
    end

    def interval_label
      seconds = min_posting_interval.to_i
      seconds % 60 == 0 ? "#{seconds / 60}分" : "#{seconds}秒"
    end
end
