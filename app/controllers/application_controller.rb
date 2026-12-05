class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user, :logged_in?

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
end
