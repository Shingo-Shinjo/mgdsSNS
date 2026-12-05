# 自宅LAN内での運用手順

このアプリを、自宅の Wi-Fi（LAN）につながっている端末だけが使える形で動かすための手順です。
**インターネットには公開しません。ルーターのポート開放はしません。**

## 起動

```sh
script/lan_server
```

1. 本番用DBの作成・更新（`bin/rails db:prepare`）
2. CSS などの書き出し（`bin/rails assets:precompile`）
3. サーバー起動（本番モード、`0.0.0.0:3000`）

起動すると `起動します： http://192.168.x.x:3000` と表示されます。同じ Wi-Fi のスマホやPCのブラウザで、そのアドレスを開きます。
止めるときは `Ctrl + C` です。

このPCからだけ見たいとき（動作確認用）：

```sh
BIND=127.0.0.1 script/lan_server
```

## ほかの端末からつながらないとき

Ubuntu のファイアウォール（ufw）が有効だと、ほかの端末からの接続が止められます。状態を確認します。

```sh
sudo ufw status
```

`Status: active` なら、**自宅LANの範囲からだけ** 3000番ポートを許可します。`192.168.1.0/24` は例です。このPCのアドレス（`hostname -I` で確認）が `192.168.0.x` なら `192.168.0.0/24` のように、自分の環境に合わせてください。

```sh
sudo ufw allow from 192.168.1.0/24 to any port 3000 proto tcp
```

`from 192.168.1.0/24` のように範囲を付けることで、LAN の外からの接続は許可しません。`sudo ufw allow 3000` のように範囲を付けずに開けることはしないでください。

## 注意点
- **HTTP（暗号化なし）です。** ログインのパスワードは LAN の中を暗号化されずに流れます。家族など、信頼できる人のいる自宅の Wi-Fi だけで使ってください。
- 開発用のデータ（`storage/development.sqlite3`）とは別の、**本番用のデータ**（`storage/production.sqlite3`）を使います。最初は空です。
- このPCの IP アドレスは、ルーターの都合で変わることがあります。つながらなくなったら、起動時に表示されるアドレスを確認してください。

## バックアップ
データはすべて `storage/` にあります（DB と、アップロードされた画像）。サーバーを止めてから、フォルダごとコピーします。

```sh
cp -r storage ~/backup/anonymous_sns-storage-$(date +%Y%m%d)
```

`config/master.key` もなくすと本番モードで起動できなくなるので、git には入れずに別の場所に保管してください。

## アップデート（コードを変えたあと）
サーバーを `Ctrl + C` で止めて、もう一度 `script/lan_server` を実行します。DB の変更（マイグレーション）と CSS の書き出しは、起動時に自動で行われます。

既存のスレッドにタグを付け直したいとき：

```sh
RAILS_ENV=production bin/rails tags:refresh
```

## 運営アカウント

投稿・返信を削除できるのは運営アカウントだけです。新規登録したユーザーを、コマンドで運営にします。

```sh
RAILS_ENV=production bin/rails "admin:grant[名前]"   # 運営にする
RAILS_ENV=production bin/rails "admin:revoke[名前]"  # 運営から外す
RAILS_ENV=production bin/rails admin:list            # 一覧
```

運営でログインすると、スレッドと返信に「削除」ボタンが出ます。スレッドを消すと、その返信もまとめて消えます。

## IP アドレス（開示請求などへの対応）

投稿・返信の IP アドレスは画面には出さず、DB にだけ記録しています。**法的な対応と連投防止以外には使いません**（プライバシーポリシーに書いた約束）。
裁判所などから求められたときは、スレッドの番号（URL の `/posts/123` の 123）から調べます。

```sh
RAILS_ENV=production bin/rails runner 'p Post.find(123).slice(:id, :ip_address, :created_at)'
RAILS_ENV=production bin/rails runner 'Post.find(123).replies.each { |r| p r.slice(:id, :ip_address, :created_at) }'
```

保存期間は **6か月** です。毎日4時に `PurgeOldIpAddressesJob` が動き、期限を過ぎた IP を消します（サーバーが動いている間だけ）。

## 本番モードの中身（参考）
| 設定 | 内容 |
|---|---|
| DB | `storage/production.sqlite3`（本体）、`_cache`・`_queue`・`_cable`（Rails 8 の Solid Cache / Queue / Cable 用） |
| バックグラウンド処理 | `SOLID_QUEUE_IN_PUMA=1` で、Webサーバー（Puma）の中で一緒に動かす（画像の解析など） |
| HTTPS | 本番は強制（HTTP → HTTPS に転送、HSTS、`secure` Cookie）。`script/lan_server` だけ `FORCE_SSL=false` で外している（LAN 内の HTTP で使うため）。公開するときは外さない |
| CSP | スクリプトは自サイトと nonce 付きのものだけ許可 |
| 秘密鍵 | `config/master.key`（git の管理外） |
