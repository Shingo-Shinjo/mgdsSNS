class Inquiry < ApplicationRecord
  # content（JSONカラム）の中身を、普通の属性のように読み書きできるようにする
  store_accessor :content, :name, :email, :message

  validates :name, length: { maximum: 50 }
  validates :email, length: { maximum: 255 }, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :message, presence: true, length: { maximum: 2000 }
end
