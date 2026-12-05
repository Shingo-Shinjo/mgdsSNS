class UsersController < ApplicationController
  before_action :reject_bots, only: :create
  # ボットによる大量登録を防ぐ
  rate_limit to: 5, within: 1.hour, only: :create, with: -> { too_many_requests }

  # GET /signup
  def new
    @user = User.new
  end

  # POST /users
  def create
    @user = User.new(user_params)

    if @user.save
      log_in(@user)
      redirect_to root_path, notice: "登録しました。ようこそ！"
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def user_params
      params.expect(user: [ :name, :password, :password_confirmation ])
    end
end
