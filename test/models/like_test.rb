require "test_helper"

class LikeTest < ActiveSupport::TestCase
  test "同じ投稿には1人1回しかいいねできない" do
    Like.create!(user: users(:bob), likeable: posts(:one))
    assert_not Like.new(user: users(:bob), likeable: posts(:one)).valid?
  end

  test "バリデーションをすり抜けてもDBのユニーク制約で止まる" do
    Like.create!(user: users(:bob), likeable: posts(:one))
    duplicate = Like.new(user: users(:bob), likeable: posts(:one))
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save!(validate: false) }
  end

  test "いいねすると likes_count が増え、取り消すと減る" do
    post = posts(:one)
    like = nil
    assert_difference -> { post.reload.likes_count }, 1 do
      like = Like.create!(user: users(:bob), likeable: post)
    end
    assert_difference -> { post.reload.likes_count }, -1 do
      like.destroy
    end
  end

  test "持ち主に通知が届く" do
    assert_difference -> { users(:alice).notifications.count }, 1 do
      Like.create!(user: users(:bob), likeable: posts(:one))
    end
  end

  test "自分の投稿・返信にはいいねできない" do
    own_post = Like.new(user: users(:alice), likeable: posts(:one))
    assert_not own_post.valid?
    assert_includes own_post.errors.full_messages, "自分の投稿にはいいねできません"

    assert_not Like.new(user: users(:bob), likeable: replies(:first)).valid?
  end

  test "持ち主のいない投稿へのいいねは通知しない" do
    assert_no_difference "Notification.count" do
      Like.create!(user: users(:alice), likeable: posts(:two))
    end
  end

  test "返信にもいいねできて、返信した人に通知が届く" do
    assert_difference -> { users(:bob).notifications.count }, 1 do
      Like.create!(user: users(:alice), likeable: replies(:first))
    end
    assert_equal "あなたの返信にいいねされました", users(:bob).notifications.last.message
  end
end
