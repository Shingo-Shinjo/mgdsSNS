require "test_helper"

class PostTest < ActiveSupport::TestCase
  test "本文が空だと保存できない" do
    post = Post.new(title: "タイトル", body: "")
    assert_not post.valid?
    assert_includes post.errors.full_messages, "本文を入力してください"
  end

  test "タイトルは省略できる" do
    assert Post.new(body: "本文だけ").valid?
  end

  test "popular は返信が多い順、同数なら新しい順" do
    newest_without_replies = Post.create!(body: "いちばん新しい")
    assert_equal [ posts(:one), newest_without_replies, posts(:two) ], Post.popular.to_a
  end
end
