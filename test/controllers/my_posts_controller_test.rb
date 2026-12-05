require "test_helper"

class My::PostsControllerTest < ActionDispatch::IntegrationTest
  test "未ログインならツールバーにログイン、ログイン後は自分の投稿が出る" do
    get root_url
    assert_select ".toolbar a[href=?]", new_session_path, text: /ログイン/
    assert_select ".toolbar a[href=?]", my_posts_path, count: 0

    log_in_as users(:alice)
    get root_url
    assert_select ".toolbar a[href=?]", my_posts_path, text: /自分の投稿/
    assert_select ".toolbar a[href=?]", new_session_path, count: 0
  end

  test "自分の投稿だけが一覧に出る" do
    log_in_as users(:alice)
    get my_posts_url
    assert_response :success
    assert_select ".thread-card", users(:alice).posts.count
    assert_select "#post_#{posts(:one).id}"
    assert_select "#post_#{posts(:two).id}", count: 0 # 匿名（未ログイン）の投稿は出ない
  end

  test "ログインしていないと見られない" do
    get my_posts_url
    assert_redirected_to new_session_url
  end
end
