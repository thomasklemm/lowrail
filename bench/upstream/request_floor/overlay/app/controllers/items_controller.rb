class ItemsController < ApplicationController
  def show
    render json: { id: params[:id].to_i, name: "Item", status: "ok" }
  end
end
