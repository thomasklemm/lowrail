# Which setting decides whether fragment cache lines are logged: the controller's own or ActionController::Base's.
require "logger"
require "action_view"
require "action_controller"
require "action_controller/log_subscriber"
require "action_controller/structured_event_subscriber" rescue nil
require "action_view/testing/resolvers"
IO_OUT = StringIO.new
ActionController::Base.logger = Logger.new(IO_OUT, formatter: ->(_, _, _, m) { "#{m}\n" })
ActiveSupport::LogSubscriber.logger = ActionController::Base.logger if ActiveSupport::LogSubscriber.respond_to?(:logger=)
[true, false].product([true, false, nil]).each do |base, own|
  ActionController::Base.enable_fragment_cache_logging = base
  ActionController::Base.perform_caching = true
  ActionController::Base.cache_store = ActiveSupport::Cache::MemoryStore.new
  k = Class.new(ActionController::Base) do
    def self.name = "PController"
    prepend_view_path ActionView::FixtureResolver.new("p/go.html.erb" => "<% cache 'k' do %>x<% end %>")
    def go = render("p/go")
    def more = (write_fragment("a", "1"); fragment_exist?("a"); expire_fragment("a"); head(:ok))
  end
  k.enable_fragment_cache_logging = own unless own.nil?
  IO_OUT.truncate(0); IO_OUT.rewind
  %i[go go more].each { |a| _, _, b = k.action(a).call(Rack::MockRequest.env_for("/")); b.each { } ; b.close if b.respond_to?(:close) }
  puts "Base=#{base} own=#{own.inspect}:", IO_OUT.string.gsub(/[\d.]+ms/, "Nms").lines.grep(/fragment/).map { |l| "  #{l}" }
end
