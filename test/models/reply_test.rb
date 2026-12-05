require "test_helper"

class ReplyTest < ActiveSupport::TestCase
  test "本文が空だと保存できない" do
    assert_not posts(:one).replies.build(body: "").valid?
  end

  test "返信すると投稿の replies_count が増える" do
    post = posts(:two)
    assert_difference -> { post.reload.replies_count }, 1 do
      post.replies.create!(body: "返信します")
    end
  end
end

class ReplyNotificationTest < ActiveSupport::TestCase
  test "スレッドに返信が付くと、スレッドを立てた人に通知が届く" do
    assert_difference -> { users(:alice).notifications.count }, 1 do
      posts(:one).replies.create!(body: "返信", user: users(:bob))
    end
    assert_equal "あなたのスレッドに返信がありました", users(:alice).notifications.last.message
  end

  test "自分のスレッドに自分で返信しても通知が届く" do
    assert_difference -> { users(:alice).notifications.count }, 1 do
      posts(:one).replies.create!(body: "自分で返信", user: users(:alice))
    end
  end

  test "持ち主のいないスレッドへの返信は通知しない" do
    assert_no_difference "Notification.count" do
      posts(:two).replies.create!(body: "匿名スレッドへの返信")
    end
  end
end
