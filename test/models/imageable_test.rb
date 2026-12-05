require "test_helper"

class ImageableTest < ActiveSupport::TestCase
  def upload(name, content_type = "image/jpeg")
    Rack::Test::UploadedFile.new(file_fixture(name), content_type)
  end

  def vips_image(record)
    record.image.blob.open { |file| Vips::Image.new_from_file(file.path) }
  end

  test "テスト用の画像には位置情報（GPS）が入っている" do
    original = Vips::Image.new_from_file(file_fixture("with_gps.jpg").to_s)
    assert_includes original.get_fields, "exif-data"
    assert original.get_fields.any? { |field| field.start_with?("exif-ifd3-GPS") }
  end

  test "保存した画像からは位置情報などのメタデータが消えている" do
    post = Post.create!(body: "写真です", image_file: upload("with_gps.jpg"))

    assert post.image.attached?
    fields = vips_image(post).get_fields
    assert_not_includes fields, "exif-data"
    assert fields.none? { |field| field.start_with?("exif-") }
  end

  test "大きい画像は長い辺が2048pxになるよう縮小される" do
    post = Post.create!(body: "大きい写真", image_file: upload("large.png", "image/png"))

    image = vips_image(post)
    assert_equal Imageable::MAX_IMAGE_EDGE, [ image.width, image.height ].max
    assert_equal "image/png", post.image.content_type
  end

  test "拡張子だけ画像のふりをしたファイルは保存できない" do
    post = Post.new(body: "偽物", image_file: upload("not_image.jpg"))

    assert_not post.valid?
    assert_includes post.errors.full_messages, "画像はJPEG・PNG・WebP・GIFのいずれかを選んでください"
  end

  test "先頭だけJPEGで中身が壊れた画像は、落ちずにエラーになる" do
    post = Post.new(body: "壊れた画像", image_file: upload("broken.jpg"))

    assert_not post.save
    assert_includes post.errors.full_messages, "画像を読み込めませんでした。別の画像を選んでください"
    assert_not post.persisted?
  end

  test "10MBを超える画像は保存できない" do
    file = upload("with_gps.jpg")
    def file.size = 11.megabytes # 本物の大きいファイルを用意せず、サイズだけ大きく見せる

    post = Post.new(body: "重い", image_file: file)
    assert_not post.valid?
    assert_includes post.errors.full_messages, "画像は10MB以下にしてください"
  end

  test "カード用の縮小版は800px以内で、メタデータが付かない" do
    post = Post.create!(body: "大きい写真", image_file: upload("large.png", "image/png"))
    thumb = post.image.variant(:thumb).processed
    image = thumb.image.blob.open { |file| Vips::Image.new_from_file(file.path) }

    assert_equal 800, [ image.width, image.height ].max
    assert image.get_fields.none? { |field| field.start_with?("exif-") }
  end

  test "返信にも画像を付けられる" do
    reply = posts(:one).replies.create!(body: "返信の写真", image_file: upload("with_gps.jpg"))
    assert reply.image.attached?
  end

  test "画像なしでも今までどおり投稿できる" do
    assert Post.create!(body: "文字だけ").persisted?
  end
end
