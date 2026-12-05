class InquiriesController < ApplicationController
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
