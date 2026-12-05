require "test_helper"

class InquiriesControllerTest < ActionDispatch::IntegrationTest
  test "フッターから問い合わせページに行ける" do
    get root_url
    assert_select ".site-footer a[href=?]", new_inquiry_path
    assert_select ".copyright", "Copyright © 2020 shingo-shinjo Inc. All Rights Reserved."
  end

  test "問い合わせを送信できる" do
    get new_inquiry_url
    assert_response :success

    assert_difference("Inquiry.count") do
      post inquiries_url, params: { inquiry: { name: "", email: "", message: "動作がおかしいです" } }
    end
    assert_redirected_to root_url
    assert_equal "動作がおかしいです", Inquiry.last.message
  end

  test "本文が空だと送信できない" do
    assert_no_difference("Inquiry.count") do
      post inquiries_url, params: { inquiry: { message: "" } }
    end
    assert_response :unprocessable_content
  end
end
