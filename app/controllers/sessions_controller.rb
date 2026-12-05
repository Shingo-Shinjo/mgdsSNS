class SessionsController < ApplicationController
  # パスワードの総当たり対策：同じIPからのログインは3分に10回まで
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: "しばらく時間をおいてから試してください。" }

  # GET /login
  def new
  end

  # POST /session
  def create
    user = User.find_by(name: params[:name].to_s.strip)

    if user&.authenticate(params[:password])
      log_in(user)
      redirect_to root_path, notice: "ログインしました。"
    else
      # 名前とパスワードのどちらが違うかは教えない（存在する名前を探られないため）
      flash.now[:alert] = "名前またはパスワードが違います。"
      render :new, status: :unprocessable_content
    end
  end

  # DELETE /session
  def destroy
    reset_session
    redirect_to root_path, notice: "ログアウトしました。"
  end
end
