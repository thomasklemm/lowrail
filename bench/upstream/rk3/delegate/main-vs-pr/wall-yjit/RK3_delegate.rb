# Rack::Utils.unescape through the delegation (Utils.unescape -> Unescape.unescape) against the PR's
# module_function export and main, with QueryParser as a control that both PR variants leave alone.
require "rack/utils"

escaped = "caf%C3%A9+au+lait+%26+cr%C3%A8me"
cookies = [
  "_ga=GA1.2.1234567890.1764489600",
  "_gid=GA1.2.987654321.1764489600",
  "_app_session=bXlTZXNzaW9uRGF0YUhlcmVBbmRNb3Jl%2Bb2YlN0ZXN0%3D%3D--5f2c1a9e8b7d6c4f3a2b1e0d9c8b7a6f5e4d3c2b",
  "locale=de",
  "theme=dark",
  "tz=Europe%2FTallinn",
  "remember_user_token=W1sxMjM0NV0sIiQyYSQxMSRhYmNkZWYiLCIxNzY0NDg5NjAwLjAiXQ%3D%3D--a1b2c3d4e5f6",
  "cart=%7B%22items%22%3A3%7D",
  "consent=analytics%2Cmarketing",
  "last_seen=2026-11-30"
].join("; ")
query = "utf8=%E2%9C%93&authenticity_token=abc%2Bdef%2Fghi%3D%3D&user%5Bname%5D=Jane+Doe" \
  "&user%5Bemail%5D=jane%40example.com&user%5Bcity%5D=Tallinn&page=2"
parser = Rack::Utils.default_query_parser

raise unless Rack::Utils.unescape(escaped) == "café au lait & crème"
raise unless Rack::Utils.parse_cookies_header(cookies).size == 10

UpstreamBench.report("Utils.unescape") { Rack::Utils.unescape(escaped) }
UpstreamBench.report("parse_cookies_header") { Rack::Utils.parse_cookies_header(cookies) }
UpstreamBench.report("QueryParser#parse_nested_query") { parser.parse_nested_query(query) }
