require "test_helper"

class NotificationsControllerTest < ActionDispatch::IntegrationTest
  test "通知を開くと一覧が出て、既読になる" do
    Like.create!(user: users(:bob), likeable: posts(:one))
    log_in_as users(:alice)

    get root_url
    assert_select ".badge", "1"

    get notifications_url
    assert_response :success
    assert_select ".notification-item.is-new", 1
    assert_equal 0, users(:alice).notifications.unread.count
  end

  test "ログインしていないと見られない" do
    get notifications_url
    assert_redirected_to new_session_url
  end
end
