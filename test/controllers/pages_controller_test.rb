require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "利用規約とプライバシーポリシーが表示され、フッターからリンクされている" do
    get terms_url
    assert_response :success
    assert_select "h1", "利用規約"
    assert_match "誹謗中傷", response.body
    assert_match "過大な負荷", response.body

    get privacy_url
    assert_response :success
    assert_select "h1", "プライバシーポリシー"
    assert_match "6か月", response.body
    assert_match "開示請求", response.body

    assert_select ".site-footer a[href=?]", terms_path
    assert_select ".site-footer a[href=?]", privacy_path
  end

  test "CSP ヘッダーが付き、importmap のスクリプトに nonce が付く" do
    get root_url
    csp = response.headers["Content-Security-Policy"]
    assert_match "script-src 'self' 'nonce-", csp
    assert_match "frame-ancestors 'none'", csp
    assert_select "script[type=importmap][nonce]"
  end
end
