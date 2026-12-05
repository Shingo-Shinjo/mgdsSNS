require "test_helper"

class PaginationTest < ActionDispatch::IntegrationTest
  setup do
    # 固定データ2件 + 23件 = 25件
    23.times { |i| Post.create!(body: "大量の投稿 #{i} #まとめ") }
  end

  test "ホームは20件ずつ表示し、次のページへ進める" do
    get root_url
    assert_select ".thread-card", 20
    assert_select ".pagination a[rel=next][href=?]", "/?page=2"
    assert_select ".pagination a[rel=prev]", 0

    get root_url(page: 2)
    assert_select ".thread-card", 5
    assert_select ".pagination a[rel=prev]"
    assert_select ".pagination a[rel=next]", 0
  end

  test "検索結果もページ分けされ、検索語が引き継がれる" do
    get search_url(q: "#まとめ")
    assert_select ".search-count", /23件/
    assert_select ".thread-card", 20
    assert_select ".pagination a[rel=next][href=?]", "/search?page=2&q=%23%E3%81%BE%E3%81%A8%E3%82%81"
  end

  test "おかしなページ番号でも落ちない" do
    get root_url(page: "abc")
    assert_response :success
    get root_url(page: 999_999)
    assert_response :success
  end
end
