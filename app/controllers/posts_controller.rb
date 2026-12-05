class PostsController < ApplicationController
  before_action :reject_bots, only: :create
  before_action :require_admin, only: :destroy
  # 連投はモデルで「1分に1本」に制限。ここでは大量の送信そのものを IP ごとに止める
  rate_limit to: 10, within: 1.minute, only: :create, with: -> { too_many_requests }

  # GET / , GET /posts
  def index
    @posts = paginate(Post.popular.with_attached_image)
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
    @post.ip_address = request.remote_ip # 法的対応と連投防止のために記録（画面には出さない）

    if @post.save
      redirect_to @post, notice: "投稿しました。"
    else
      render :new, status: :unprocessable_content
    end
  end

  # DELETE /posts/1 （運営のみ）
  def destroy
    Post.find(params.expect(:id)).destroy!
    redirect_to root_path, notice: "スレッドを削除しました。", status: :see_other
  end

  private
    def post_params
      params.expect(post: [ :title, :body, :image_file ])
    end
end
