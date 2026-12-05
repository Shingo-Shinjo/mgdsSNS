require "test_helper"

class LikesControllerTest < ActionDispatch::IntegrationTest
  test "ログインしていないといいねできない" do
    assert_no_difference("Like.count") do
      post post_like_url(posts(:one))
    end
    assert_redirected_to new_session_url
  end

  test "いいねして、もう一度押すと取り消せる（Turbo Stream でボタンだけ返す）" do
    log_in_as users(:bob)
    post_record = posts(:one)

    assert_difference("Like.count", 1) do
      post post_like_url(post_record), as: :turbo_stream
    end
    assert_response :success
    assert_match "is-liked", response.body

    assert_no_difference("Like.count") do
      post post_like_url(post_record), as: :turbo_stream
    end

    assert_difference("Like.count", -1) do
      delete post_like_url(post_record), as: :turbo_stream
    end
  end

  test "自分の投稿にはいいねできず、ボタンも押せない表示になる" do
    log_in_as users(:alice)
    assert_no_difference("Like.count") do
      post post_like_url(posts(:one)), as: :turbo_stream
    end

    get post_url(posts(:one))
    assert_select "#like_post_#{posts(:one).id} .like-button.is-own"
    assert_select "#like_post_#{posts(:one).id} form", 0
  end

  test "返信にもいいねできる" do
    log_in_as users(:alice)
    assert_difference -> { replies(:first).reload.likes_count }, 1 do
      post reply_like_url(replies(:first))
    end
  end
end
