# 投稿・返信に画像を1枚付けられるようにする共通処理。
#
# フォームからは image_file（仮想属性）で受け取り、
#   1. 中身のバイト列で種類とサイズをチェック（validate）
#   2. 保存直前に位置情報などのメタデータを削除し、大きすぎる画像は縮小（before_save）
#   3. 加工したものを Active Storage の image として保存
# という流れにする。元のファイルをそのまま保存しないので、EXIF の位置情報が公開されることはない。
module Imageable
  extend ActiveSupport::Concern

  # 受け付ける種類 => 保存するときの拡張子
  IMAGE_FORMATS = {
    "image/jpeg" => "jpg",
    "image/png" => "png",
    "image/webp" => "webp",
    "image/gif" => "gif"
  }.freeze
  MAX_IMAGE_SIZE = 10.megabytes
  MAX_IMAGE_EDGE = 2048 # 保存時の長い辺の上限(px)

  included do
    has_one_attached :image do |attachable|
      # ホームのカード用の縮小版。初めて表示されたときに作られる（こちらもメタデータは付けない）
      attachable.variant :thumb, resize_to_limit: [ 800, 800 ], saver: { strip: true }
    end

    attr_accessor :image_file

    validate :validate_image_file, if: -> { image_file.present? }
    before_save :attach_sanitized_image, if: -> { image_file.present? }
  end

  # GIF は縮小版を作るとアニメーションが止まるので、元の画像をそのまま使う
  def image_for_card
    image.content_type == "image/gif" ? image : image.variant(:thumb)
  end

  private
    def detected_image_type
      @detected_image_type ||= Marcel::MimeType.for(image_file.tempfile)
    end

    def validate_image_file
      unless image_file.respond_to?(:tempfile)
        errors.add(:image_file, :invalid)
        return
      end

      if image_file.size > MAX_IMAGE_SIZE
        errors.add(:image_file, :image_too_large, count: MAX_IMAGE_SIZE / 1.megabyte)
      elsif !IMAGE_FORMATS.key?(detected_image_type)
        errors.add(:image_file, :image_type)
      end
    end

    def attach_sanitized_image
      content_type = detected_image_type
      extension = IMAGE_FORMATS.fetch(content_type)
      basename = File.basename(image_file.original_filename.to_s, ".*").presence || "image"
      io = content_type == "image/gif" ? File.open(image_file.tempfile.path, "rb") : sanitize(extension)

      self.image = { io: io, filename: "#{basename}.#{extension}", content_type: content_type }
    rescue Vips::Error, ImageProcessing::Error
      # 壊れた画像など、libvips で読めなかった場合は保存を止めてエラーを出す
      errors.add(:image_file, :image_broken)
      throw :abort
    end

    # 縮小 → メタデータ(EXIF/GPSなど)を削除して保存し直す
    def sanitize(extension)
      processed = ImageProcessing::Vips
        .source(image_file.tempfile.path) # 読み込み時に EXIF の向きが自動で反映される
        .resize_to_limit(MAX_IMAGE_EDGE, MAX_IMAGE_EDGE)
        .convert(extension)
        .saver(strip: true)
        .call
      File.open(processed.path, "rb")
    end
end
