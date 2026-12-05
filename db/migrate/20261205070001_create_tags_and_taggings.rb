class CreateTagsAndTaggings < ActiveRecord::Migration[8.1]
  def change
    create_table :tags do |t|
      t.string :name, null: false # 正規化済み（全角→半角、小文字）
      t.timestamps
    end
    add_index :tags, :name, unique: true

    # 投稿とタグの中間テーブル（多対多）
    create_table :taggings do |t|
      t.references :post, null: false, foreign_key: true
      t.references :tag, null: false, foreign_key: true
      t.timestamps
    end
    add_index :taggings, [ :post_id, :tag_id ], unique: true
  end
end
