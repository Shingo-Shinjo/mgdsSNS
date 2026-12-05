class CreateLikes < ActiveRecord::Migration[8.1]
  def change
    create_table :likes do |t|
      t.references :user, null: false, foreign_key: true
      # ポリモーフィック：Post にも Reply にもいいねできる
      t.references :likeable, polymorphic: true, null: false

      t.timestamps
    end
    # 1人が同じ投稿にいいねできるのは1回まで（DBで保証）
    add_index :likes, [ :user_id, :likeable_type, :likeable_id ], unique: true

    add_column :posts, :likes_count, :integer, null: false, default: 0
    add_column :replies, :likes_count, :integer, null: false, default: 0
  end
end
