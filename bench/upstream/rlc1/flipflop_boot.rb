# boots a minimal app with flipflop 2.8.0 in development; prints whether features load and reload
ENV["RAILS_ENV"] = "development"
require "tmpdir"; require "logger"; ROOT = Dir.mktmpdir; Dir.mkdir("#{ROOT}/config"); File.write("#{ROOT}/config/features.rb", "Flipflop.configure do\n  strategy :default\n  feature :world, default: true\nend\n")
require "active_record/railtie"; require "action_controller/railtie"; require "action_view/railtie"
$:.unshift(Gem.find_files_from_load_path("x").then { Dir["#{Gem.dir}/gems/flipflop-*/lib"].max }); require "flipflop"
class App < Rails::Application
  config.root = ROOT; config.eager_load = false; config.secret_key_base = "x"; config.logger = Logger.new(nil); config.hosts.clear
end
begin
  App.initialize!; puts "boots; Flipflop.world? #{Flipflop.world?.inspect}; reloaders #{App.reloaders.map { _1.class.name }}"
rescue NoMethodError => e then puts "#{e.class}: #{e.message.lines.first.strip}", e.backtrace.first[%r{gems/.*}] end
