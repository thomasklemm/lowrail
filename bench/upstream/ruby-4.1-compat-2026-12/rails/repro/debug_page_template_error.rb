env = Rack::MockRequest.env_for("http://localhost/boom", "REMOTE_ADDR" => "127.0.0.1", "HTTP_HOST" => "localhost")
status, _, body = Rails.application.call(env)
html = body.each.to_a.join
puts "error_highlight #{ErrorHighlight::VERSION} from #{$LOADED_FEATURES.grep(/error_highlight\/base/).first}"
puts "status=#{status} debug_page=#{html.include?("Action Controller: Exception caught")} highlight=#{html.include?("error_highlight")}"
