class SearchesController < ApplicationController
  # 検索は LIKE で全件を見るので重い。連続で大量に投げられないようにする
  rate_limit to: 30, within: 1.minute, with: -> { too_many_requests }

  # GET /search?q=猫  /search?q=%23雑談
  def show
    @search = PostSearch.new(params[:q])
    results = @search.results
    @total = results.count unless @search.blank?
    @posts = paginate(results)
  end
end
