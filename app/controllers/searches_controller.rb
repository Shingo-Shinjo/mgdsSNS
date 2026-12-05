class SearchesController < ApplicationController
  # GET /search?q=猫  /search?q=%23雑談
  def show
    @search = PostSearch.new(params[:q])
    @posts = @search.results
  end
end
