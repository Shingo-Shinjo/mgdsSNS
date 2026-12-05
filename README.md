# メガデスちゃんねる

気軽に話せる匿名SNS。Twitter のつぶやきのように、1つの投稿がスレッドになり、そこに返信がぶら下がる掲示板風のSNSです。

## 主な機能
- スレッドの投稿・返信（画面上は常に「匿名」）
- ホームは返信の多い順に2列で表示
- ユーザー登録・ログイン（任意）、いいね（1人1回）、通知
- 画像の添付（位置情報などのメタデータは保存前に削除）
- `#タグ` とキーワードでの検索
- お問い合わせフォーム

仕組みの詳しい説明は [docs/architecture.md](docs/architecture.md) にまとめています。
自宅LAN内での運用手順は [docs/operations.md](docs/operations.md) にあります。

## 動かし方

必要なもの：Ruby 3.4.11、SQLite、libvips（画像処理）

```sh
sudo apt install -y libvips42t64   # Ubuntu の場合
bundle install
bin/rails db:prepare
bin/rails server                   # http://localhost:3000
```

## テスト

```sh
bin/rails test
bin/rubocop
```

## 技術
Ruby on Rails 8.1 / SQLite / Hotwire（Turbo・Stimulus）/ importmap / Active Storage + libvips / Minitest
