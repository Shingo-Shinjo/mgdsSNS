require "test_helper"

class TagTest < ActiveSupport::TestCase
  test "# と ＃ の直後の文字がタグになり、記号や空白で終わる" do
    assert_equal %w[雑談 rails 猫好き], Tag.extract("今日は#雑談。＃Rails と #猫好き、よろしく")
  end

  test "大文字小文字・全角半角はそろえ、重複は1つにする" do
    assert_equal %w[rails], Tag.extract("#Rails #rails ＃ＲＡＩＬＳ")
  end

  test "数字だけ・URLの#・単語の途中の#はタグにしない" do
    assert_equal [], Tag.extract("#123 https://example.com/page#top abc#def &#123;")
  end

  test "数字を含むタグや長音記号はOK" do
    assert_equal %w[rails8 ラーメン], Tag.extract("#Rails8 #ラーメン")
  end
end
