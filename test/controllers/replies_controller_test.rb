require "test_helper"

class RepliesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @post = posts(:two)
  end

  test "返信できる" do
    assert_difference("@post.replies.count") do
      post post_replies_url(@post), params: { reply: { body: "返信です" } }
    end

    assert_redirected_to post_url(@post, anchor: "reply_#{Reply.last.id}")
  end

  test "空の返信はエラーを出してスレッド画面に戻る" do
    assert_no_difference("Reply.count") do
      post post_replies_url(@post), params: { reply: { body: "" } }
    end

    assert_response :unprocessable_content
    assert_select ".form-errors", /返信を入力してください/
  end
end
