require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "登録するとログイン状態になる" do
    assert_difference("User.count") do
      post users_url, params: { user: { name: "carol", password: "password123", password_confirmation: "password123" } }
    end
    assert_redirected_to root_url
    follow_redirect!
    assert_select ".account-name", /carol/
  end

  test "正しいパスワードでログイン、ログアウトできる" do
    log_in_as users(:alice)
    assert_redirected_to root_url

    delete session_url
    assert_redirected_to root_url
    follow_redirect!
    assert_select ".toolbar a[href=?]", new_session_path, text: /ログイン/
  end

  test "パスワードが違うとログインできない" do
    log_in_as users(:alice), password: "wrong-password"
    assert_response :unprocessable_content
    assert_select ".flash-alert", "名前またはパスワードが違います。"
  end
end
