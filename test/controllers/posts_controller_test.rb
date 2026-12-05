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

  test "編集と削除のルートはない" do
    assert_raises(NameError) { edit_post_url(@post) }
    delete "/posts/#{@post.id}"
    assert_response :not_found
  end
end
