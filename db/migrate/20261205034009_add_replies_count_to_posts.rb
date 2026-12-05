class AddRepliesCountToPosts < ActiveRecord::Migration[8.1]
  def change
    # counter_cache 用。返信が付くたびに Rails が自動で +1 する
    add_column :posts, :replies_count, :integer, null: false, default: 0
    # ホームの「返信が多い順 → 新しい順」の並び替え用
    add_index :posts, [ :replies_count, :created_at ]
  end
end
