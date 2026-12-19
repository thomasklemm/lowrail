# frozen_string_literal: true

require "puma"
require "puma/server"
require "puma/log_writer"

SERVER = Puma::Server.new(->(_e) { [200, {}, []] }, nil, date_header: false, queue_requests: true, log_writer: Puma::LogWriter.strings)
BUF = Puma::IOBuffer.new

ENV_KA = { "REQUEST_METHOD" => "GET", "SERVER_PROTOCOL" => "HTTP/1.1", "HTTP_CONNECTION" => "keep-alive" }.freeze
ENV_CLOSE = { "REQUEST_METHOD" => "GET", "SERVER_PROTOCOL" => "HTTP/1.1", "HTTP_CONNECTION" => "close" }.freeze

HEADERS_RACK3_8 = {
  "content-type" => "text/html; charset=utf-8",
  "x-frame-options" => "SAMEORIGIN",
  "x-content-type-options" => "nosniff",
  "etag" => 'W/"abc123def456"',
  "cache-control" => "max-age=0, private, must-revalidate",
  "set-cookie" => "_app_session=abcdef123456; path=/; httponly; samesite=lax",
  "x-request-id" => "01234567-89ab-cdef-0123-456789abcdef",
  "x-runtime" => "0.012345",
}.freeze

HEADERS_RACK2_8 = HEADERS_RACK3_8.transform_keys { |k| k.split("-").map(&:capitalize).join("-") }.freeze

HEADERS_CUSTOM_8 = (1..8).each_with_object({}) { |i, h| h["x-custom-#{i}"] = "value-#{i}" }.freeze

UpstreamBench.report("str_headers_rack3_8_keepalive") do
  BUF.reset
  SERVER.send(:str_headers, ENV_KA, 200, HEADERS_RACK3_8, BUF, true)
end

UpstreamBench.report("str_headers_rack3_8_close") do
  BUF.reset
  SERVER.send(:str_headers, ENV_CLOSE, 200, HEADERS_RACK3_8, BUF, true)
end

UpstreamBench.report("str_headers_rack2_8_uppercase") do
  BUF.reset
  SERVER.send(:str_headers, ENV_KA, 200, HEADERS_RACK2_8, BUF, true)
end

UpstreamBench.report("str_headers_custom_8_lowercase") do
  BUF.reset
  SERVER.send(:str_headers, ENV_KA, 200, HEADERS_CUSTOM_8, BUF, true)
end

UpstreamBench.report("request_has_close_keepalive") do
  SERVER.send(:request_has_close?, ENV_KA)
end

UpstreamBench.report("request_has_close_close") do
  SERVER.send(:request_has_close?, ENV_CLOSE)
end
