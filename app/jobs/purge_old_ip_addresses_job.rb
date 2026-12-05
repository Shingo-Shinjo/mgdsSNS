# 保存期間（6か月）を過ぎた投稿・返信の IP アドレスを消す。投稿そのものは残す。
# 本番では config/recurring.yml で毎日1回動かす。
class PurgeOldIpAddressesJob < ApplicationJob
  RETENTION = 6.months

  queue_as :default

  def perform
    cutoff = RETENTION.ago
    [ Post, Reply ].sum do |model|
      model.where(created_at: ...cutoff).where.not(ip_address: nil).update_all(ip_address: nil)
    end
  end
end
