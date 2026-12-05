# Be sure to restart your server when you modify this file.

# CSP（コンテンツセキュリティポリシー）：ブラウザに「このサイトで読み込んでよいもの」を伝える。
# XSS でスクリプトを埋め込まれても、ブラウザが実行しないようにするための二重の対策。
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src     :self
    policy.font_src        :self, :data
    policy.img_src         :self, :data
    policy.object_src      :none
    policy.base_uri        :self
    policy.form_action     :self
    policy.frame_ancestors :none # 他サイトの iframe に埋め込ませない（クリックジャッキング対策）
    # スクリプトは自サイトのファイルと、nonce（リクエストごとの乱数）付きのものだけ
    policy.script_src      :self
    # スタイルは自サイトのファイルと、Turbo のプログレスバーなどのインラインスタイルを許可する
    policy.style_src       :self, :unsafe_inline
  end

  # importmap のインラインスクリプトに付ける nonce。リクエストごとに推測できない値にする
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
end
