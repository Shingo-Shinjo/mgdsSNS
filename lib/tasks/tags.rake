namespace :tags do
  desc "既存のスレッドの本文から #タグ を取り出して付け直す"
  task refresh: :environment do
    Post.find_each(&:refresh_tags!)
    puts "スレッド #{Post.count}件のタグを付け直しました（タグ #{Tag.count}種類）"
  end
end
