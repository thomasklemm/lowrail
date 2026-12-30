# Ordinary in-place changes to settings and callback objects, in an initializer and after boot. Prints one line per change.
require "logger"
require "tmpdir"
require "rails"
%w[action_controller action_view active_record active_job action_mailer active_model].each { |f| require "#{f}/railtie" }
ENV["DATABASE_URL"] = "sqlite3::memory:"
$results = Hash.new { |h, k| h[k] = [] }

class Audit
  attr_reader :count
  def initialize = @count = 0
  def before_save(*) = @count += 1
  def before(*) = @count += 1
  def validate(record) = (@seen ||= []) << record.class.name
end

def changes
  {
    "ActionMailer::Base.default_url_options[:host] =" => -> { ActionMailer::Base.default_url_options[:host] = "a.example" },
    "Rails.application.routes.default_url_options[:host] =" => -> { Rails.application.routes.default_url_options[:host] = "a.example" },
    "Rails.application.config.action_mailer.default_url_options merge!" => -> { (Rails.application.config.action_mailer.default_url_options ||= {}).merge!(host: "a") },
    "controller default_url_options[:locale] =" => -> { Class.new(ActionController::Base).default_url_options[:locale] = :de },
    "ActionMailer::Base.smtp_settings[:address] =" => -> { ActionMailer::Base.smtp_settings[:address] = "x" },
    "ActionMailer::Base.default_params merge" => -> { ActionMailer::Base.default(from: "x@y") },
    "ActionMailer::Base.deliveries <<" => -> { ActionMailer::Base.deliveries << 1 },
    "field_error_proc" => -> { ActionView::Base.field_error_proc = proc { |t, _| t } },
    "sanitized_allowed_tags <<" => -> { ActionView::Base.sanitized_allowed_tags << "table" },
    "sanitized_allowed_attributes <<" => -> { ActionView::Base.sanitized_allowed_attributes << "style" },
    "ActionText-free Loofah list" => -> { Rails::HTML5::SafeListSanitizer.allowed_tags << "table" },
    "Time::DATE_FORMATS[:x] =" => -> { Time::DATE_FORMATS[:short_de] = "%d.%m." },
    "Date::DATE_FORMATS[:x] =" => -> { Date::DATE_FORMATS[:short_de] = "%d.%m." },
    "Mime::Type.register" => -> { Mime::Type.register("application/x-a#{rand(1e9.to_i)}", :"a#{rand(1e9.to_i)}") },
    "ActionController add_renderer" => -> { ActionController::Renderers.add(:"r#{rand(1e9.to_i)}") { |o, _| o.to_s } },
    "template handler" => -> { ActionView::Template.register_template_handler(:"h#{rand(1e9.to_i)}", ->(t, s) { s }) },
    "filter_parameters <<" => -> { Rails.application.config.filter_parameters << :secret_code },
    "filter_attributes <<" => -> { ActiveRecord::Base.filter_attributes << :secret_code },
    "filter_attributes +=" => -> { ActiveRecord::Base.filter_attributes += [:other] },
    "Rails.application.config.x hash" => -> { Rails.application.config.x.foo = {}; Rails.application.config.x.foo[:a] = 1 },
    "config_for result change" => -> { Rails.application.config.x.bar.baz = 1 },
    "I18n.load_path <<" => -> { I18n.load_path << "x.yml" },
    "backtrace_cleaner.add_silencer" => -> { Rails.backtrace_cleaner.add_silencer { |l| l.include?("zz") } },
    "SchemaDumper.ignore_tables <<" => -> { ActiveRecord::SchemaDumper.ignore_tables << "spatial" },
    "query_log_tags <<" => -> { ActiveRecord::QueryLogs.tags += [:x] },
    "native_database_types[:x] =" => -> { ActiveRecord::ConnectionAdapters::SQLite3Adapter::NATIVE_DATABASE_TYPES[:x] = { name: "x" } },
    "native_database_types[:string][:limit]" => -> { ActiveRecord::ConnectionAdapters::SQLite3Adapter::NATIVE_DATABASE_TYPES[:string][:limit] = 191 },
    "XmlMini::PARSING[x] =" => -> { ActiveSupport::XmlMini::PARSING["x"] = proc { |v| v } },
    "Response.default_charset =" => -> { ActionDispatch::Response.default_charset = "utf-8" },
    "wrap_parameters exclude" => -> { ActionController::ParamsWrapper::EXCLUDE_PARAMETERS << "x" },
    "always_permitted_parameters <<" => -> { ActionController::Parameters.always_permitted_parameters << "x" },
    "ActiveJob custom serializer" => -> { ActiveJob::Serializers.add_serializers(Class.new(ActiveJob::Serializers::ObjectSerializer) { def klass = Regexp }) },
    "ActiveJob.queue_name_prefix <<" => -> { ActiveJob::Base.queue_name_prefix = +"a"; ActiveJob::Base.queue_name_prefix << "b" },
    "error subscriber" => -> { Rails.error.subscribe(Class.new { def report(*, **) = nil }.new) },
    "callback object with state (AR)" => -> { audit = Audit.new; m = Class.new(ActiveRecord::Base) { self.table_name = "users"; before_save audit }; m.new.run_callbacks(:save); audit.count == 1 or raise "count #{audit.count}" },
    "callback object with state (controller)" => -> { audit = Audit.new; c = Class.new(ActionController::Base) { before_action audit; def index = head(:ok) }; c.action(:index).call(Rack::MockRequest.env_for("/")); audit.count == 1 or raise "count #{audit.count}" },
    "validates_with instance state" => -> { v = Class.new(ActiveModel::Validator) { def validate(r) = (@seen ||= []) << 1 }; m = Class.new { include ActiveModel::Model; def self.name = "M"; validates_with v }; m.new.valid? },
    "column default change in place" => -> { c = Class.new { include ActiveModel::Model; include ActiveModel::Attributes; attribute :tags, default: [] }; c.new.tags << 1; c.new.tags == [] or raise "shared" },
    "attribute default change in place (AR)" => -> { m = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "U"; attribute :tags, :json, default: [] }; m.new.tags << 1; raise "shared" if m.new.tags != [] },
    "string attribute default <<" => -> { m = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "U"; attribute :nick, :string, default: "a" }; m.new.nick << "b"; raise "shared" if m.new.nick != "a" },
    "db default <<" => -> { m = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "U" }; m.new.role << "b"; raise "shared" if m.new.role != "user" },
    "record string <<" => -> { m = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "U" }; m.create!(name: "a"); r = m.last; r.name << "b"; r.changed? or raise "not changed" },
    "pluck result change" => -> { ActiveRecord::Base.connection.select_values("SELECT 'a'").first << "b" },
    "select_all rows change" => -> { ActiveRecord::Base.connection.select_all("SELECT 'a' AS a").to_a.first["a"] << "b" },
    "select_rows change" => -> { ActiveRecord::Base.connection.select_rows("SELECT 'a'").first << 1 },
    "relation to_a <<" => -> { m = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "U" }; m.all.to_a << 1 },
    "attribute_names <<" => -> { m = Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "U" }; m.new.attribute_names << "x" },
    "errors.full_messages <<" => -> { Class.new { include ActiveModel::Model; def self.name = "M" }.new.errors.full_messages << "x" },
    "session options / cookies hash" => -> { Rails.application.config.session_options[:secure] = true },
    "Time.current with changed zone list" => -> { ActiveSupport::TimeZone::MAPPING["Custom"] = "Europe/Berlin" },
    "tag option hash reuse" => -> { o = { class: ["a"], data: { a: 1 } }; ActionController::Base.helpers.tag.div("x", **o); o[:class] << "b"; o[:data][:b] = 1 },
    "helpers cycle/number format options" => -> { o = { unit: +"€" }; ActionController::Base.helpers.number_to_currency(1, o); o[:unit] << "x"; o[:precision] = 1 },
    "request params change" => -> { c = Class.new(ActionController::Base) { def index = (params[:q] << "x"; params[:l] << "y"; request.path << "z"; render(plain: params[:q])) }; r = c.action(:index).call(Rack::MockRequest.env_for("/?q=a&l[]=b")); r[0] == 200 or raise "status" },
    "controller_name <<" => -> { ActionController::Base.helpers; Class.new(ActionController::Base) { def self.name = "PostsController" }.controller_name << "x" },
    "controller_path <<" => -> { Class.new(ActionController::Base) { def self.name = "PostsController" }.controller_path << "x" },
    "action_methods <<" => -> { Class.new(ActionController::Base) { def self.name = "PostsController" }.action_methods << "x" },
    "Mime[:html].to_s <<" => -> { Mime[:html].to_s << "; charset=x" },
    "model_name.human <<" => -> { Class.new { include ActiveModel::Model; def self.name = "BlogPost" }.model_name.human << "x" },
    "model_name.plural <<" => -> { Class.new { include ActiveModel::Model; def self.name = "BlogPost" }.model_name.plural << "x" },
    "table_name <<" => -> { m = Class.new(ActiveRecord::Base) { def self.name = "User" }; m.table_name << "_x" },
    "to_partial_path <<" => -> { Class.new { include ActiveModel::Model; def self.name = "BlogPost" }.new.to_partial_path << "x" },
    "Rails.env <<" => -> { Rails.env.dup << "x" },
  }
end

def probe
  changes.each do |name, change|
    $results[name] << begin
      change.call
      "ok"
    rescue StandardError, LoadError => e
      "#{e.class}: #{e.message.lines.first.to_s.chomp[0, 60]}"
    end
  end
end

class App < Rails::Application
  config.root = Dir.mktmpdir
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "x" * 64
  config.active_support.deprecation = :silence
  initializer "app.settings" do
    ActiveRecord::Schema.verbose = false
    ActiveRecord::Base.connection.create_table(:users, force: true) { |t| t.string :name; t.string :role, default: "user" }
    probe
  end
end
App.initialize!
probe
$results.each { |name, values| puts "#{name.ljust(66)} #{values.uniq.size == 1 ? values.first : values.join(" | ")}" }
