# frozen_string_literal: true

# ZSC1 part 3: run with `bundle exec rails runner PATH APP` in a census copy, with and without TD1_HAL_DELETE=1
# (or TD1_HAL_DELETE_APP=1). Prints whether http_accept_language's middleware is in the stack and, for signed-out
# locale-sensitive pages, each response's status, Content-Language, <html lang> and a digest of the body with
# per-request tokens removed, under several Accept-Language headers. Diff the two outputs.
require "digest"
app = ARGV.fetch(0)
stack = Rails.application.middleware.map(&:name)
puts "middleware present: #{stack.include?("HttpAcceptLanguage::Middleware")}"
paths = { "mastodon" => %w[/about /explore /auth/sign_in /api/v2/instance], "loomio" => %w[/ /dashboard /g/WA8QCpo0 /d/YR418cL3 /p/U8gSiYKp] }.fetch(app)
langs = [nil, "de", "fr-CH, fr;q=0.9, en;q=0.8", "ja", "pt-BR,pt;q=0.9", "xx", "*"]
scrub = ->(b) { b.gsub(/content="[^"]+" name="style-nonce"/, "STYLE_NONCE").gsub(/(csrf-token" content=|nonce=|authenticity_token" value=|"csrf_token":|data-csrf)["']?[^"'\s>]+/, '\1X').gsub(/\b[0-9a-f]{32,}\b/, "H").gsub(/\d{10,}/, "N") }
paths.product(langs).each_with_index do |(path, lang), n|
  $stdout.flush
  env = Rack::MockRequest.env_for("https://localhost#{path}", "HTTP_HOST" => "localhost", "HTTPS" => "on", "REMOTE_ADDR" => "198.51.100.#{n + 1}")
  env["HTTP_ACCEPT_LANGUAGE"] = lang if lang
  status, headers, body = Rails.application.call(env)
  text = +""
  body.each { text << _1 }
  body.close if body.respond_to?(:close)
  if (dump = ENV["ZSC_DUMP"])
    File.write(File.join(dump, "#{path.tr("/", "_")}-#{langs.index(lang)}.html"), scrub.(text))
  end
  puts [path, lang.inspect, status, headers["location"].to_s, headers["content-language"], text[/<html[^>]*lang="([^"]+)"/, 1], Digest::SHA256.hexdigest(scrub.(text))[0, 12]].join(" | ")
end
