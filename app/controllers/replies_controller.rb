class RepliesController < ApplicationController
  before_action :reject_bots, only: :create
  before_action :require_admin, only: :destroy
  rate_limit to: 20, within: 1.minute, only: :create, with: -> { too_many_requests }

  # POST /posts/:post_id/replies
  def create
    @post = Post.find(params.expect(:post_id))
    @reply = @post.replies.build(reply_params)
    @reply.user = current_user # 未ログインなら nil
    @reply.ip_address = request.remote_ip # 法的対応と連投防止のために記録（画面には出さない）

    if @reply.save
      redirect_to post_path(@post, anchor: helpers.dom_id(@reply)), notice: "返信しました。"
    else
      # 失敗したらスレッド画面をエラー付きで表示し直す
      @replies = @post.replies.with_attached_image.order(:created_at)
      render "posts/show", status: :unprocessable_content
    end
  end

  # DELETE /replies/1 （運営のみ）
  def destroy
    reply = Reply.find(params.expect(:id))
    reply.destroy!
    redirect_to post_path(reply.post), notice: "返信を削除しました。", status: :see_other
  end

  private
    def reply_params
      params.expect(reply: [ :body, :image_file ])
    end
end
