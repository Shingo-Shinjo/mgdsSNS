class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user, :logged_in?, :admin?

  PER_PAGE = 20
  MAX_PAGE = 1000 # 極端に深いページ（重い OFFSET）を要求されないように上限を付ける

  private
    # session にはユーザーIDだけを入れておき、リクエストごとにDBから引く
    def current_user
      return @current_user if defined?(@current_user)

      @current_user = session[:user_id] && User.find_by(id: session[:user_id])
    end

    def logged_in?
      current_user.present?
    end

    def log_in(user)
      reset_session # セッション固定攻撃の対策。ログインのたびにセッションを作り直す
      session[:user_id] = user.id
    end

    def require_login
      return if logged_in?

      redirect_to new_session_path, alert: "ログインしてください。"
    end

    def admin?
      current_user&.admin? || false
    end

    # 運営だけが使える操作。画面にボタンを出さないだけでなく、サーバー側でも必ず確かめる
    def require_admin
      head :forbidden unless admin?
    end

    # ボット対策（ハニーポット）：人には見えない「website」欄に入力があればボットとみなす
    def reject_bots
      head :unprocessable_content if params[:website].present?
    end

    # 回数制限に引っかかったときの共通の返し方
    def too_many_requests
      redirect_back_or_to root_path, alert: "短い時間に操作が集中しています。しばらく待ってから試してください。"
    end

    # 1ページ PER_PAGE 件に区切る。1件多く取って「次のページがあるか」を判定する
    def paginate(scope, per: PER_PAGE)
      @page = params[:page].to_i.clamp(1, MAX_PAGE)
      records = scope.offset((@page - 1) * per).limit(per + 1).to_a
      @next_page = @page + 1 if records.size > per && @page < MAX_PAGE
      @prev_page = @page - 1 if @page > 1
      records.first(per)
    end
end
