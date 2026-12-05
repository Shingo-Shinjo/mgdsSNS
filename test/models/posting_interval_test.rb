require "test_helper"

class PostingIntervalTest < ActiveSupport::TestCase
  test "ログイン中はユーザーごとに、スレッドは1分あける" do
    Post.create!(body: "1本目", user: users(:bob), ip_address: "10.0.0.1")
    second = Post.new(body: "2本目", user: users(:bob), ip_address: "10.0.0.2") # IP を変えても同じユーザーなら不可
    assert_not second.valid?
    assert_includes second.errors.full_messages, "連続では投稿できません。前の投稿から1分あけてください"

    assert Post.new(body: "別の人", user: users(:alice), ip_address: "10.0.0.1").valid?
  end

  test "未ログインは IP アドレスごとに数える" do
    Post.create!(body: "1本目", ip_address: "10.0.0.1")
    assert_not Post.new(body: "同じIP", ip_address: "10.0.0.1").valid?
    assert Post.new(body: "別のIP", ip_address: "10.0.0.2").valid?
  end

  test "1分たてば投稿できる" do
    Post.create!(body: "1本目", ip_address: "10.0.0.1")
    travel 61.seconds do
      assert Post.new(body: "2本目", ip_address: "10.0.0.1").valid?
    end
  end

  test "返信は10秒あければよい" do
    posts(:one).replies.create!(body: "返信1", ip_address: "10.0.0.1")
    reply = posts(:one).replies.build(body: "返信2", ip_address: "10.0.0.1")
    assert_not reply.valid?
    assert_includes reply.errors.full_messages, "連続では投稿できません。前の投稿から10秒あけてください"

    travel 11.seconds do
      assert posts(:one).replies.build(body: "返信3", ip_address: "10.0.0.1").valid?
    end
  end

  test "スレッドと返信は別々に数える" do
    Post.create!(body: "スレッド", ip_address: "10.0.0.1")
    assert posts(:one).replies.build(body: "すぐ返信", ip_address: "10.0.0.1").valid?
  end
end
