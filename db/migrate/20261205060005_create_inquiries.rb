class CreateInquiries < ActiveRecord::Migration[8.1]
  def change
    create_table :inquiries do |t|
      # 名前・メール・本文を JSON でまとめて保存する
      t.json :content, null: false, default: {}

      t.timestamps
    end
  end
end
