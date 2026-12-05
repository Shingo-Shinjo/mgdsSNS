require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "パスワードはハッシュ化して保存される" do
    user = User.create!(name: "carol", password: "password123", password_confirmation: "password123")
    assert_not_equal "password123", user.password_digest
    assert user.authenticate("password123")
    assert_not user.authenticate("wrong")
  end

  test "名前は重複できない（大文字小文字も区別しない）" do
    user = User.new(name: "ALICE", password: "password123")
    assert_not user.valid?
    assert_includes user.errors.full_messages, "名前はすでに使われています"
  end

  test "パスワードは8文字以上" do
    assert_not User.new(name: "dave", password: "short").valid?
  end
end
