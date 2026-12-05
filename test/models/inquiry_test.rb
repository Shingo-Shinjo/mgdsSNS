require "test_helper"

class InquiryTest < ActiveSupport::TestCase
  test "内容は JSON カラムにまとめて保存される" do
    inquiry = Inquiry.create!(name: "山田", email: "yamada@example.com", message: "こんにちは")
    raw = Inquiry.connection.select_value("SELECT content FROM inquiries WHERE id = #{inquiry.id}")
    assert_equal({ "name" => "山田", "email" => "yamada@example.com", "message" => "こんにちは" }, JSON.parse(raw))
  end

  test "本文は必須、メールアドレスは形式をチェックする" do
    assert_not Inquiry.new(message: "").valid?
    assert_not Inquiry.new(message: "本文", email: "not-an-email").valid?
    assert Inquiry.new(message: "本文だけ").valid?
  end
end
