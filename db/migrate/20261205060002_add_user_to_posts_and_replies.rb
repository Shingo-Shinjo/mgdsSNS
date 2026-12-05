class AddUserToPostsAndReplies < ActiveRecord::Migration[8.1]
  def change
    # 未ログインでも投稿・返信できるので null を許可する
    add_reference :posts, :user, null: true, foreign_key: true
    add_reference :replies, :user, null: true, foreign_key: true
  end
end
