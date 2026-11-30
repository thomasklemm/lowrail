# The Snails benchmark's /up action (snails-benchmark apps/micro/rails-api), without health-check silencing.
class OkController < ActionController::API
  def show
    render json: { "status" => "ok" }
  end
end
