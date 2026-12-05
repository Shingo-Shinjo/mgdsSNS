require "test_helper"

class PurgeOldIpAddressesJobTest < ActiveJob::TestCase
  test "保存期間は6か月（プライバシーポリシーの記載と同じ）" do
    assert_equal 6.months, PurgeOldIpAddressesJob::RETENTION
  end

  test "6か月を過ぎた IP だけを消し、投稿は残す" do
    old_post = Post.create!(body: "古い", ip_address: "10.0.0.1", created_at: 7.months.ago)
    old_reply = posts(:one).replies.create!(body: "古い返信", ip_address: "10.0.0.2", created_at: 7.months.ago)
    new_post = Post.create!(body: "新しい", ip_address: "10.0.0.3")

    assert_equal 2, PurgeOldIpAddressesJob.perform_now

    assert_nil old_post.reload.ip_address
    assert_nil old_reply.reload.ip_address
    assert_equal "10.0.0.3", new_post.reload.ip_address
    assert Post.exists?(old_post.id)
  end
end
