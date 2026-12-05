require "test_helper"

class SearchesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @post = Post.create!(title: "猫の話", body: "うちの猫 #雑談 です")
  end

  test "ワードで検索できる" do
    get search_url(q: "うちの猫")
    assert_response :success
    assert_select ".search-summary", /「うちの猫」の検索結果/
    assert_select "#post_#{@post.id}"
  end

  test "本文のタグはタグ検索へのリンクになり、押すとそのタグのスレッドが出る" do
    get post_url(@post)
    assert_select ".post-card a.hashtag[href=?]", search_path(q: "#雑談"), text: "#雑談"

    get search_path(q: "#雑談")
    assert_select ".hashtag-title", "#雑談"
    assert_select "#post_#{@post.id}"
  end

  test "ホームのカードでもタグがリンクになる" do
    get root_url
    assert_select "#post_#{@post.id} a.hashtag", "#雑談"
  end

  test "本文のHTMLはエスケープされる（タグのリンクだけが有効）" do
    evil = Post.create!(body: "<script>alert(1)</script> #安全")
    get post_url(evil)
    assert_no_match "<script>alert(1)</script>", response.body
    assert_match "&lt;script&gt;", response.body
    assert_select ".post-card a.hashtag", "#安全"
  end

  test "見つからないとき・空のとき" do
    get search_url(q: "存在しない言葉")
    assert_select ".empty-message", /見つかりませんでした/

    get search_url
    assert_select ".search-help"
  end

  test "ツールバーと右サイドバーに検索がある" do
    get root_url
    assert_select ".toolbar a[href=?]", search_path, text: /検索/
    assert_select ".sidebar-right form.search-form[action=?]", search_path
  end
end
