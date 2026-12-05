module My
  # ログイン中のユーザー自身の投稿一覧。URL にユーザーIDを含めず current_user から引くので、
  # 他人の一覧は見られない
  class PostsController < ApplicationController
    before_action :require_login

    # GET /my/posts
    def index
      @total = current_user.posts.count
      @posts = paginate(current_user.posts.with_attached_image.order(created_at: :desc))
    end
  end
end
