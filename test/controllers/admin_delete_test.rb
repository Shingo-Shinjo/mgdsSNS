require "test_helper"

class AdminDeleteTest < ActionDispatch::IntegrationTest
  test "運営はスレッドを削除できる（返信も一緒に消える）" do
    log_in_as users(:admin)
    get post_url(posts(:one))
    assert_select ".post-card .admin-delete"

    assert_difference -> { Post.count } => -1, -> { Reply.count } => -2 do
      delete post_url(posts(:one))
    end
    assert_redirected_to root_url
  end

  test "運営は返信を削除でき、返信数も減る" do
    log_in_as users(:admin)
    assert_difference -> { posts(:one).reload.replies_count }, -1 do
      delete reply_url(replies(:first))
    end
    assert_redirected_to post_url(posts(:one))
  end

  test "一般ユーザーや未ログインでは削除できず、ボタンも出ない" do
    get post_url(posts(:one))
    assert_select ".admin-delete", 0
    assert_no_difference("Post.count") { delete post_url(posts(:one)) }
    assert_response :forbidden

    log_in_as users(:alice) # スレッドの持ち主でも運営でなければ不可
    get post_url(posts(:one))
    assert_select ".admin-delete", 0
    assert_no_difference("Reply.count") { delete reply_url(replies(:first)) }
    assert_response :forbidden
  end
end
