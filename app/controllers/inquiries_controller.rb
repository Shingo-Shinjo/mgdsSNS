class InquiriesController < ApplicationController
  before_action :reject_bots, only: :create
  rate_limit to: 5, within: 10.minutes, only: :create, with: -> { too_many_requests }

  # GET /contact
  def new
    @inquiry = Inquiry.new
  end

  # POST /contact
  def create
    @inquiry = Inquiry.new(inquiry_params)

    if @inquiry.save
      redirect_to root_path, notice: "お問い合わせを送信しました。ありがとうございました。"
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def inquiry_params
      params.expect(inquiry: [ :name, :email, :message ])
    end
end
