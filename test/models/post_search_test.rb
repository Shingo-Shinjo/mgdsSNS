require "test_helper"

class PostSearchTest < ActiveSupport::TestCase
  setup do
    @cat = Post.create!(title: "猫の話", body: "うちの猫がかわいい #雑談 #猫")
    @dog = Post.create!(body: "犬の散歩に行った #雑談")
    @rails = Post.create!(body: "Rails 8 の勉強中 #Rails")
    @percent = Post.create!(body: "割引率は100%でした")
  end

  def search(query) = PostSearch.new(query).results.to_a

  test "投稿するとタグが付く" do
    assert_equal %w[猫 雑談], @cat.tags.pluck(:name).sort
  end

  test "ワードはタイトルと本文から探す" do
    assert_equal [ @cat ], search("かわいい")
    assert_equal [ @cat ], search("猫の話")
  end

  test "返信の中身は検索しない" do
    @dog.replies.create!(body: "かわいい犬ですね")
    assert_equal [ @cat ], search("かわいい")
  end

  test "#タグで検索できる（全角＃・大文字も同じ扱い）" do
    assert_equal [ @dog, @cat ], search("#雑談")
    assert_equal [ @rails ], search("＃RAILS")
  end

  test "空白区切りはすべてを満たすもの（AND）" do
    assert_equal [ @cat ], search("#雑談 かわいい")
    assert_equal [ @cat ], search("#雑談　#猫") # 全角スペースも区切りになる
    assert_equal [], search("#雑談 Rails")
  end

  test "% や _ はワイルドカードではなく文字として探す" do
    assert_equal [ @percent ], search("100%")
    assert_equal [], search("_")
  end

  test "空の入力では何も返さない" do
    assert PostSearch.new("   ").blank?
    assert_equal [], search("")
  end

  test "既存の投稿もタグを付け直せる" do
    old = Post.create!(body: "前の投稿")
    old.update_columns(body: "あとから #追加") # コールバックを通さずに本文だけ変える
    old.refresh_tags!
    assert_equal %w[追加], old.reload.tags.pluck(:name)
  end

  test "返信の #〜 はタグにならない" do
    assert_no_difference "Tag.count" do
      @dog.replies.create!(body: "#返信タグ")
    end
  end
end
