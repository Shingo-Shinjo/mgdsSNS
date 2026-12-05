class LikesController < ApplicationController
  before_action :require_login
  rate_limit to: 60, within: 1.minute, with: -> { too_many_requests }
  before_action :set_likeable

  # POST /posts/:post_id/like , POST /replies/:reply_id/like
  def create
    begin
      Like.find_or_create_by!(user: current_user, likeable: @likeable)
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
      # 2回目のいいね（同時押し）や自分の投稿へのいいねは保存されない。何もせずにボタンを返す
    end
    respond_with_button
  end

  # DELETE /posts/:post_id/like , DELETE /replies/:reply_id/like
  def destroy
    current_user.likes.find_by(likeable: @likeable)&.destroy
    respond_with_button
  end

  private
    def set_likeable
      @likeable = params[:reply_id] ? Reply.find(params[:reply_id]) : Post.find(params[:post_id])
    end

    # ページ全体ではなく、ハートのボタンだけを差し替える（スクロール位置を保つため）
    def respond_with_button
      @likeable.reload
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            helpers.dom_id(@likeable, :like),
            partial: "likes/button", locals: { likeable: @likeable }
          )
        end
        format.html { redirect_back_or_to root_path }
      end
    end
end
