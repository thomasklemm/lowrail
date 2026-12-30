require "pathname"; module Rails; def self.root = Pathname("/nowhere"); end
require "action_controller"; require "action_view"; require "action_view/testing/resolvers"; require "stringio"
class C < ActionController::Base
  self.view_paths = [ActionView::FixtureResolver.new(
    "layouts/l.html.erb" => "<html><%= yield %></html>",
    "c/ascii_utf8.html.erb" => "<p>x</p>\n<%= raise \"bad \\xff\" %>\n",
    "c/umlaut_utf8.html.erb" => "<p>grün</p>\n<%= raise \"bad \\xff\" %>\n<p>süß</p>\n",
    "c/umlaut_binary.html.erb" => "<p>grün</p>\n<%= raise \"bad \\xff\".b %>\n<p>süß</p>\n",
    "c/umlaut_latin1.html.erb" => "<p>grün</p>\n<%= raise \"grün\".encode('ISO-8859-1') %>\n<p>süß</p>\n",
    "c/umlaut_json.html.erb" => "<p>grün</p>\n<%= JSON.parse(\"{\\xff\".b) %>\n<p>süß</p>\n",
    "c/umlaut_plain.html.erb" => "<p>grün</p>\n<%= raise 'kaboom' %>\n<p>süß</p>\n")]
  layout "l"
  %w[ascii_utf8 umlaut_utf8 umlaut_binary umlaut_latin1 umlaut_json umlaut_plain].each { |a| define_method(a) { render a, stream: ENV["PLAIN"].nil? } }
end
require "json"
puts "AV #{ActionView.version} #{ActionView::StreamingTemplateRenderer::Body.instance_method(:log_error).source_location[0][0,60]} AS #{ActiveSupport.method(:gem_version).source_location[0][0,50]}"
C.action_methods.to_a.sort.each do |a|
  io = StringIO.new; ActionView::Base.logger = ActiveSupport::Logger.new(io)
  body = +"".b
  r = begin
    _, _, b = C.action(a).call(Rack::MockRequest.env_for("/", "HTTP_VERSION" => "HTTP/1.1", "SERVER_PROTOCOL" => "HTTP/1.1"))
    b.each { |p| body << p.b }; "ok"
  rescue Exception => e then "RAISED #{e.class}: #{e.message.b[0,60]} @ #{e.backtrace.grep_v(/gems/).first(3).map { _1.sub(%r{.*/(lib|app)/}, "") }.join(" < ")}" end
  puts "%-15s redirect=%-5s logged=%-5s %s" % [a, body.include?("/500.html"), io.string.b.include?("Template::Error (") , r]
end
