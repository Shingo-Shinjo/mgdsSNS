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
