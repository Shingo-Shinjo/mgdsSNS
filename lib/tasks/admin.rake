namespace :admin do
  desc "ユーザーを運営アカウントにする（例：bin/rails \"admin:grant[名前]\"）"
  task :grant, [ :name ] => :environment do |_task, args|
    user = User.find_by!(name: args.fetch(:name))
    user.update!(admin: true)
    puts "#{user.name} を運営アカウントにしました。"
  end

  desc "運営アカウントを外す（例：bin/rails \"admin:revoke[名前]\"）"
  task :revoke, [ :name ] => :environment do |_task, args|
    user = User.find_by!(name: args.fetch(:name))
    user.update!(admin: false)
    puts "#{user.name} を運営アカウントから外しました。"
  end

  desc "運営アカウントの一覧"
  task list: :environment do
    names = User.where(admin: true).pluck(:name)
    puts names.empty? ? "運営アカウントはありません。" : names.join("\n")
  end
end
