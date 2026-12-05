# メガデスちゃんねる 実装の仕組み

「気軽に話せる匿名SNS」の作りを、機能ごとに「何を・どう・なぜそうしたか」でまとめたドキュメントです。
面接で自分の言葉で説明できるようにすることを目的にしています。

---

## 1. 全体像

| 項目 | 内容 |
|---|---|
| フレームワーク | Ruby on Rails 8.1 |
| DB | SQLite（開発・本番とも） |
| 画面の動き | Hotwire（Turbo / Stimulus）、importmap（Node.js なしで JavaScript を読み込む） |
| CSS | 素の CSS 1ファイル（`app/assets/stylesheets/application.css`）、Propshaft で配信 |
| 画像 | Active Storage ＋ libvips |
| テスト | Minitest（`bin/rails test`）、コードスタイルは RuboCop（`bin/rubocop`） |

### 設計の考え方
- **掲示板に近いSNS**：Twitter の「つぶやき」が1つずつスレッドになるイメージ。スレッドに返信がぶら下がる。
- **画面上は常に匿名**：ログインしても名前は表示しない。ユーザーとの紐づけは、いいねの重複防止・通知・「自分の投稿」のためだけに使う。
- **ログインは任意**：閲覧・スレッド作成・返信は未ログインでもできる。いいね・通知・自分の投稿はログインが必要。

### 画面構成（Twitter 風の3列）
```
┌────────────┬──────────────────────┬────────────┐
│ 左ツールバー │ 中央（一覧・スレッド）   │ 右サイドバー │
│ ホーム       │                      │ 検索欄      │
│ 検索         │  スレッドのカード×2列  │ トレンド     │
│ 通知（未読数）│                      │ 広告枠（仮）  │
│ ログイン／    │                      │            │
│   自分の投稿 │                      │            │
│ 投稿する     │                      │            │
└────────────┴──────────────────────┴────────────┘
                 フッター（お問い合わせ・権利表記）
```
- 幅が狭いと右サイドバーを隠し、さらに狭いと左はアイコンだけになる。
- スマホでは左ツールバーが画面下のタブバーになる（スレッドの2列は保つ）。

---

## 2. テーブルの関係

```mermaid
erDiagram
    users ||--o{ posts : "立てた（任意）"
    users ||--o{ replies : "書いた（任意）"
    users ||--o{ likes : "付けた"
    users ||--o{ notifications : "受け取る"
    posts ||--o{ replies : "返信"
    posts ||--o{ taggings : ""
    tags  ||--o{ taggings : ""
    posts ||--o{ likes : "likeable"
    replies ||--o{ likes : "likeable"
    likes ||--o{ notifications : "notifiable"
    replies ||--o{ notifications : "notifiable"

    users { string name "ユニーク" string password_digest "bcrypt" }
    posts { string title text body int replies_count int likes_count int user_id "NULL可" }
    replies { int post_id text body int likes_count int user_id "NULL可" }
    likes { int user_id string likeable_type int likeable_id }
    notifications { int recipient_id string notifiable_type int notifiable_id datetime read_at }
    tags { string name "ユニーク・正規化済み" }
    taggings { int post_id int tag_id }
    inquiries { json content "名前・メール・本文" }
```

ほかに Active Storage の3テーブル（`active_storage_blobs` など）が画像の管理に使われています。

| テーブル | 役割 | ポイント |
|---|---|---|
| `posts` | スレッド（最初の投稿） | `user_id` は NULL 可（未ログインでも投稿できる） |
| `replies` | 返信 | 必ずどれか1つの `post` にぶら下がる（1対多） |
| `users` | ユーザー | パスワードは bcrypt のハッシュで保存 |
| `likes` | いいね | **ポリモーフィック**（Post にも Reply にも付く） |
| `notifications` | 通知 | これも**ポリモーフィック**（Like か Reply についての通知） |
| `tags` / `taggings` | タグ | **多対多**を中間テーブルで表す |
| `inquiries` | お問い合わせ | 中身を **JSON カラム**にまとめて保存 |

---

## 3. 機能ごとの仕組み

### 3-1. スレッドと返信（`Post` / `Reply`）
- `Post has_many :replies`、`Reply belongs_to :post`。
- **counter_cache**：`posts.replies_count` を持ち、返信が保存されるたびに Rails が自動で +1 する。
  - なぜ：ホームを「返信が多い順」に並べるとき、毎回 `COUNT` すると投稿が増えるほど遅くなる。数を持っておけば `ORDER BY replies_count` だけで済む。並び替え用のインデックスも付けている。
- ホームの並び順は `Post.popular`（返信が多い順 → 同数なら新しい順）。
- 返信の送信先は `/posts/:post_id/replies`（**ネストしたルーティング**）。URL を見ればどのスレッドへの返信か分かる。
- 編集・削除は外している（誰でも消せる状態を避けるため）。

### 3-2. ユーザー登録・ログイン（`User` / `SessionsController`）
- `has_secure_password`：パスワードを **bcrypt のハッシュ**にして `password_digest` に保存。DB が漏れても元のパスワードは分からない。
- ログイン状態は session（暗号化された Cookie）に `user_id` だけを入れて管理する。
- 対策として入れているもの：
  - **セッション固定攻撃**：ログインのたびに `reset_session` で作り直す。
  - **総当たり攻撃**：`rate_limit to: 10, within: 3.minutes` でログインの試行回数を制限。
  - **ユーザー名の探り出し**：失敗時は「名前またはパスワードが違います」とだけ出し、どちらが違うかは教えない。
- 名前の重複チェックは大文字小文字を区別しない（`ALICE` と `alice` は同じ扱い）。

### 3-3. いいね（`Like`）
- **ポリモーフィック関連**：`likeable_type`（"Post" か "Reply"）と `likeable_id` の2カラムで、1つのテーブルで両方に対応する。
- **1人1回まで**を二重に守る：
  1. Rails のバリデーション（`uniqueness`）で分かりやすいエラーにする
  2. DB のユニークインデックス `(user_id, likeable_type, likeable_id)` で最終的に止める
  - なぜ二重か：バリデーションは「確認してから保存」なので、ほぼ同時に2回押されるとすり抜けることがある。最後は DB が止める。
- **自分の投稿・返信にはいいねできない**（`Like#cannot_like_own_content`）。画面でもボタンを押せない表示にする。
- もう一度押すと取り消し（トグル）。数は `likes_count`（counter_cache）で持つ。
- **Turbo Stream**：押したときはハートの部分だけを差し替える。ページ全体を再読み込みしないので、スクロール位置が戻らない。

### 3-4. 通知（`Notification`）
- `Reply` と `Like` の `after_create` コールバックで通知を作る。
  - 自分のスレッドに返信が付いた → 「あなたのスレッドに返信がありました」
  - 自分のスレッド・返信にいいねされた → 「〜にいいねされました」
  - 自分のスレッドへの自分の返信は通知しない（自分にはいいねできないので、いいねの通知も他人からだけ）。
  - 持ち主のいない（未ログインで作った）投稿には通知先がないので作らない。
- 未読は `read_at` が NULL のもの。ツールバーにバッジで数を出し、通知ページを開くと既読にする。

### 3-5. 自分の投稿（`My::PostsController`）
- `current_user.posts` から一覧を作る。URL にユーザーIDを入れない（`/my/posts`）ので、URL を書き換えて他人の一覧を見ることができない。
- `namespace :my` にまとめ、「ログイン中の自分向けの機能」だと分かるようにしている。

### 3-6. 画像（`Imageable` concern）
- `Post` と `Reply` で共通の処理なので **Concern** にまとめて両方で `include` している。
- フォームからは `image_file`（仮想属性）で受け取り、次の順で処理する：
  1. **種類のチェック**：拡張子ではなく**ファイルの中身（先頭のバイト列）**で判定（Marcel）。JPEG / PNG / WebP / GIF のみ。10MB まで。
  2. **加工**（`before_save`）：libvips で、長い辺を 2048px までに縮小し、**位置情報（GPS）などの EXIF メタデータを削除**してから保存。
     - なぜ：スマホの写真には撮影場所が入っていることが多い。そのまま公開すると、匿名でも自宅が特定されうる。
     - 写真の向きは、メタデータを消す前に画像そのものに反映されるので、横倒しにならない。
  3. 壊れた画像は libvips の読み込みエラーを捕まえて、保存せずにエラーを表示。
- GIF はアニメーションを保つため加工しない（GIF には位置情報が入らない）。
- 表示：
  - ホームのカード：800px の縮小版（variant）を 16:9 の枠に `object-fit: cover` で収める → 縦長・横長でもカードの形が崩れない。
  - スレッド画面：`max-width: 100%` と `height: auto` で画面幅に合わせて縮小。高さにも上限を付けている。

### 3-7. タグ（`Tag` / `Tagging`）
- 本文・タイトルの `#〜`（全角 `＃` も可）をタグにする。抽出の正規表現は `Tag::HASHTAG` の1か所だけ。
  - 「今日は#雑談」のように日本語の直後でもタグになる。
  - 数字だけ（`#123`）・URL の `#top`・`abc#def` はタグにしない。
  - `#Rails` と `＃ＲＡＩＬＳ` は同じタグ（NFKC 正規化＋小文字化）。
- `Post` の `after_save` で本文からタグを取り出して付け直す。既存データには `bin/rails tags:refresh`。
- 本文の表示では、エスケープした本文の中のタグ部分だけを検索へのリンクにする（`link_hashtags`）。
- 返信の中の `#〜` はタグにしない（検索対象が最初の投稿だけなので、それに合わせた）。

### 3-8. 検索（`PostSearch`）
- 入力を空白で区切り、`#〜` はタグ、それ以外はワードとして扱う。条件はすべて満たすもの（AND）。
- ワードは**スレッドのタイトルと本文だけ**を `LIKE` で探す（返信は対象外）。
- 検索ロジックをクラスに切り出しているので、コントローラーは2行だけで、テストもしやすい。
- **SQLインジェクション対策**：入力値は必ずプレースホルダーで渡す。`%` と `_` もエスケープするので、`100%` を検索しても「何でも一致」にならない。

### 3-9. お問い合わせ（`Inquiry`）
- 名前・メール・本文を `content`（JSON カラム）にまとめて保存。
- `store_accessor :content, :name, :email, :message` で、普通のカラムと同じようにフォーム・バリデーションが書ける。

---

### 3-10. 公開に向けた運営機能
- **連投の制限**（`PostingInterval` concern）：スレッドは前の投稿から1分、返信は10秒あける。ログイン中はユーザーごと、未ログインは IP アドレスごとに数える。モデルのバリデーションなので、画面のエラーとして表示できる。
- **回数制限**（Rails 8 の `rate_limit`）：1分あたりの投稿・いいね・検索の回数を、IP ごとに上限で止める。上の連投制限より手前で、大量のリクエストそのものを止める役目。
- **IP アドレスの記録**：`posts.ip_address` / `replies.ip_address`。画面には出さない。目的は開示請求などの法的対応と、連投・スパムの防止だけ（プライバシーポリシーに明記）。
- **6か月で自動削除**：`PurgeOldIpAddressesJob` を Solid Queue の定期実行（`config/recurring.yml`、毎日4時）で動かし、古い IP を NULL にする。投稿自体は残す。
- **運営アカウント**：`users.admin`。`bin/rails "admin:grant[名前]"` で付ける。運営だけにスレッド・返信の削除ボタンが出て、サーバー側でも `require_admin` で確認する（ボタンを隠すだけでは、直接リクエストを送られると消せてしまうため）。
- **ボット対策（ハニーポット）**：人には見えない入力欄 `website` をフォームに置き、入力があればボットとみなして弾く。
- **ページ分け**：ホーム・検索・自分の投稿は20件ずつ。`LIMIT 21` で1件多く取り、次のページがあるかを判定する（全件を数える `COUNT` を毎回しなくて済む）。
- **利用規約・プライバシーポリシー**：`PagesController`（`/terms`、`/privacy`）。投稿フォームに同意の一文を置く。内容はひな形なので、公開前に専門家の確認を受ける。
- **HTTPS の強制**：本番は `config.force_ssl` が有効（HTTP → HTTPS へ転送、HSTS、Cookie に `secure`）。自宅LANで HTTP のまま使う `script/lan_server` だけ `FORCE_SSL=false` にする。
- **CSP**：読み込んでよいスクリプトを自サイトと nonce 付きのものだけにする。XSS で `<script>` が混ざっても、ブラウザが実行しない。

## 4. セキュリティ対策のまとめ

| 脅威 | 対策 | 場所 |
|---|---|---|
| パスワード漏えい | bcrypt でハッシュ化 | `User`（`has_secure_password`） |
| セッション固定攻撃 | ログイン時に `reset_session` | `ApplicationController#log_in` |
| 総当たり | ログインの回数制限 | `SessionsController`（`rate_limit`） |
| CSRF | Rails 標準のトークン検証 | 全フォーム |
| XSS | ERB の自動エスケープ。タグのリンク化もエスケープ後に行う | `ApplicationHelper#link_hashtags` |
| SQLインジェクション | プレースホルダー、`LIKE` の特殊文字エスケープ | `PostSearch` |
| 不正なパラメータ | Strong Parameters（`params.expect`） | 各コントローラー |
| 画像の偽装 | 中身のバイト列で種類を判定 | `Imageable` |
| 位置情報の流出 | EXIF/GPS を削除して保存 | `Imageable` |
| いいねの重複 | バリデーション＋ユニークインデックス | `Like`、マイグレーション |
| 他人のデータの閲覧 | `current_user` から引く（URL に ID を入れない） | `My::PostsController` など |
| 権限のない削除 | サーバー側で運営かどうかを確認（`head :forbidden`） | `ApplicationController#require_admin` |
| 連投・スパム | 投稿間隔のバリデーション＋`rate_limit` | `PostingInterval`、各コントローラー |
| ボットの自動投稿 | ハニーポット | `shared/_honeypot`、`reject_bots` |
| 通信の盗聴・改ざん | HTTPS の強制、HSTS、`secure` Cookie | `config/environments/production.rb` |
| XSS（二重の対策） | CSP（nonce） | `config/initializers/content_security_policy.rb` |
| クリックジャッキング | CSP の `frame-ancestors 'none'` | 同上 |
| 既知の脆弱性 | `bin/brakeman` と `bin/bundler-audit` で確認し、gem を更新 | `Gemfile.lock` |

---

## 5. テスト
- `bin/rails test` で全テスト（モデル・コントローラー）が動く。
- 例：
  - いいねは DB のユニーク制約でも重複が止まること
  - 保存した画像に EXIF（GPS）が残っていないこと（GPS 入りのテスト画像を使う）
  - 拡張子だけ `.jpg` の偽物ファイルや、壊れた画像がエラーになること
  - 検索で `%` がワイルドカードにならないこと、返信の中身では見つからないこと
  - 本文の `<script>` がエスケープされること

---

## 6. 面接で聞かれそうなこと

**Q. なぜ返信数をカラムで持っているのですか？**
A. ホームを返信の多い順に並べるためです。毎回数えるとデータが増えるほど遅くなるので、counter_cache で返信のたびに数を更新し、並び替えはカラムを見るだけにしています。

**Q. いいねの「1人1回」はどう保証していますか？**
A. バリデーションと DB のユニークインデックスの二重です。バリデーションだけだと同時に押されたときにすり抜けるので、最後は DB が止めます。テストでも確認しています。

**Q. ポリモーフィック関連を使った理由は？**
A. いいねをスレッドにも返信にも付けたかったからです。テーブルを2つ作らずに、`likeable_type` と `likeable_id` で相手を表しています。通知も同じ仕組みで「いいね」と「返信」の両方を扱っています。

**Q. 匿名SNSとして気をつけたことは？**
A. 画面に名前を出さないことに加えて、画像の位置情報を保存前に消しています。ユーザーと投稿の紐づけは、いいねの重複防止や通知のためだけに使っています。

**Q. 匿名なのに IP アドレスを記録するのはなぜ？**
A. 誹謗中傷などで発信者情報の開示請求を受けたときに、運営として対応できるようにするためです。画面には出さず、目的と6か月の保存期間をプライバシーポリシーに書き、期限を過ぎたものは定期実行のジョブで自動的に消しています。

**Q. 運営の削除ボタンは、ボタンを隠すだけで安全ですか？**
A. 安全ではないので、サーバー側でも確認しています。ボタンを隠すのは見た目の話で、URL に直接 DELETE を送ることはできるからです。コントローラーの `before_action` で運営でなければ 403 を返し、テストでも確認しています。

**Q. ページ分けで工夫したことは？**
A. 20件表示するときに21件取り、21件目があれば「次へ」を出しています。全件数を数える必要がないので、投稿が増えても速さが変わりにくいです。

**Q. 検索の処理をクラスに分けたのはなぜ？**
A. 入力をワードとタグに分ける処理や、SQL の組み立てをコントローラーに書くと読みにくく、テストもしにくいからです。`PostSearch` にまとめて、単体でテストしています。

---

## 7. 今後の課題
- 本番運用の自動起動（今は `script/lan_server` を手で起動する。手順は [operations.md](operations.md)）
- 投稿者本人による削除
- 公開する場合のサーバー・ドメイン・HTTPS 証明書の用意（自宅のPCからは公開しない）
- 利用規約・プライバシーポリシーの専門家による確認
- トレンドを「よく使われているタグ」の集計にする
- 通報・NGワードなど、荒らし対策
