class AddAdminAndIpAddresses < ActiveRecord::Migration[8.1]
  def change
    # 運営アカウントかどうか。画面からは変えられず、コマンド（admin:grant）でだけ変える
    add_column :users, :admin, :boolean, null: false, default: false

    # 投稿者の IP アドレス。画面には出さない。6か月を過ぎたら定期ジョブで消す
    add_column :posts, :ip_address, :string
    add_column :replies, :ip_address, :string

    # 連投チェック（同じIP・同じユーザーの直近の投稿）と、古いIPの削除を速くする
    add_index :posts, [ :ip_address, :created_at ]
    add_index :posts, [ :user_id, :created_at ]
    add_index :replies, [ :ip_address, :created_at ]
    add_index :replies, [ :user_id, :created_at ]
  end
end
