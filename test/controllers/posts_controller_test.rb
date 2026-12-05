require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @post = posts(:one)
  end

  test "ホームに説明文とスレッドが出る" do
    get root_url
    assert_response :success
    assert_select ".site-tagline", "気軽に話せる匿名SNS"
    assert_select ".thread-card", 2
  end

  test "should get new" do
    get new_post_url
    assert_response :success
  end

  test "should create post" do
    assert_difference("Post.count") do
      post posts_url, params: { post: { body: "新しい投稿", title: "タイトル" } }
    end

    assert_redirected_to post_url(Post.last)
  end

  test "本文が空なら投稿できない" do
    assert_no_difference("Post.count") do
      post posts_url, params: { post: { body: "", title: "タイトル" } }
    end

    assert_response :unprocessable_content
  end

  test "スレッド画面に返信と返信フォームが出る" do
    get post_url(@post)
    assert_response :success
    assert_select ".reply-card", 2
    assert_select "form.reply-form"
  end

  test "ログインして投稿すると自分のユーザーに紐づくが、画面は匿名のまま" do
    log_in_as users(:bob)
    post posts_url, params: { post: { body: "ログインして投稿" } }
    created = Post.last
    assert_equal users(:bob), created.user

    follow_redirect!
    assert_select ".post-card .anonymous-label", "匿名"
    assert_select ".post-card", text: /bob/, count: 0
  end

  test "画像付きで投稿すると、スレッド画面とホームに画像が出る" do
    post posts_url, params: { post: { body: "写真付き", image_file: fixture_file_upload("with_gps.jpg", "image/jpeg") } }
    created = Post.last
    assert created.image.attached?

    follow_redirect!
    assert_select ".post-card .post-image img"

    get root_url
    assert_select "#post_#{created.id}.has-image .card-image img"
  end

  test "画像以外のファイルではエラーになる" do
    assert_no_difference("Post.count") do
      post posts_url, params: { post: { body: "偽物", image_file: fixture_file_upload("not_image.jpg", "image/jpeg") } }
    end
    assert_response :unprocessable_content
    assert_select ".form-errors", /画像はJPEG/
  end

  test "未ログインでも投稿でき、ユーザーには紐づかない" do
    post posts_url, params: { post: { body: "匿名で投稿" } }
    assert_nil Post.last.user
  end

  test "編集と削除のルートはない" do
    assert_raises(NameError) { edit_post_url(@post) }
    delete "/posts/#{@post.id}"
    assert_response :not_found
  end
end
