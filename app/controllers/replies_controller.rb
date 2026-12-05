class RepliesController < ApplicationController
  # POST /posts/:post_id/replies
  def create
    @post = Post.find(params.expect(:post_id))
    @reply = @post.replies.build(reply_params)
    @reply.user = current_user # 未ログインなら nil

    if @reply.save
      redirect_to post_path(@post, anchor: helpers.dom_id(@reply)), notice: "返信しました。"
    else
      # 失敗したらスレッド画面をエラー付きで表示し直す
      @replies = @post.replies.with_attached_image.order(:created_at)
      render "posts/show", status: :unprocessable_content
    end
  end

  private
    def reply_params
      params.expect(reply: [ :body, :image_file ])
    end
end
