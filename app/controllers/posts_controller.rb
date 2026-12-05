class PostsController < ApplicationController
  # GET / , GET /posts
  def index
    @posts = Post.popular.with_attached_image
  end

  # GET /posts/1 （スレッド画面）
  def show
    @post = Post.find(params.expect(:id))
    @replies = @post.replies.with_attached_image.order(:created_at)
    @reply = Reply.new
  end

  # GET /posts/new
  def new
    @post = Post.new
  end

  # POST /posts
  def create
    @post = Post.new(post_params)
    @post.user = current_user # 未ログインなら nil（匿名のまま）

    if @post.save
      redirect_to @post, notice: "投稿しました。"
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def post_params
      params.expect(post: [ :title, :body, :image_file ])
    end
end
