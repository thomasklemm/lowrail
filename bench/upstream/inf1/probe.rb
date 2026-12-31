# Boots two applications in one process, as gem suites and engines' tests do.
require "rails"
require "active_support/railtie"
def boot(name)
  Rails.application = nil
  ActiveSupport::Dependencies.autoload_paths = []
  ActiveSupport::Dependencies.autoload_once_paths = []
  app = Class.new(Rails::Application) { config.eager_load = false; config.logger = Logger.new(nil); config.root = __dir__ }
  Object.const_set(name, app)
  app.initialize!
  puts "#{name}: booted, #{"person".pluralize}, #{"equipment".pluralize}"
rescue => e
  puts "#{name}: #{e.class}: #{e.message[0, 70]}"
end
puts Rails.version
boot :First
boot :Second
{ "Inflections" => ActiveSupport::Inflector.inflections, "Uncountables" => ActiveSupport::Inflector.inflections.uncountables }.each do |name, object|
  2.times { object.freeze }
  puts "#{name}#freeze twice: ok"
rescue => e
  puts "#{name}#freeze twice: #{e.class}"
end
