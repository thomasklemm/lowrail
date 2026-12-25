# bin/rails runner PATH in an app with the boom route and `<%= nil.upcase %>`: debug page check plus highlighted spans
load File.join(__dir__, "debug_page_template_error.rb")
html = Rails.application.call(Rack::MockRequest.env_for("http://localhost/boom", "REMOTE_ADDR" => "127.0.0.1", "HTTP_HOST" => "localhost"))[2].each.to_a.join
puts "prism=#{Prism::VERSION rescue "-"} spans=#{html.scan(/<span class="error_highlight">(.*?)<\/span>/).flatten.first(3).inspect}"
