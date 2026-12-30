# Public methods of Rails classes with their parameters, one per line. compare_signatures.py lists what became narrower.
ENV["DATABASE_URL"] = "sqlite3::memory:"
require "logger"; require "tmpdir"; require "rails"
%w[active_record/railtie action_controller/railtie action_view/railtie action_mailer/railtie active_job/railtie action_cable/engine].each { |f| require f }
class App < Rails::Application; config.load_defaults Rails::VERSION::STRING.to_f; config.eager_load = true; config.root = Dir.mktmpdir; config.secret_key_base = "a" * 64; config.logger = Logger.new(nil); end
App.initialize!
%w[active_support/all active_support/testing/time_helpers action_dispatch/testing/integration active_record/connection_adapters/sqlite3_adapter arel].each { |f| begin; require f; rescue LoadError, NameError => e; warn "#{f}: #{e.message}"; end }
seen = {}
walk = lambda do |m|
  next if seen.key?(m) || (m.name rescue nil).nil?
  seen[m] = :rails
  (m.constants(false) rescue []).each do |c|
    v = begin m.const_get(c, false); rescue Exception; next; end
    next unless Module === v
    walk.(v) if Module === v && v.name.to_s.match?(/\A(Active|Action|Rails|Arel|AbstractController|Mime)/)
  end
end
%i[ActiveSupport ActiveModel ActiveRecord ActiveJob ActionController ActionDispatch ActionView ActionMailer ActionCable AbstractController Arel Rails Mime].each { |c| walk.(Object.const_get(c)) }
[String, Array, Hash, Integer, Float, Numeric, Time, Date, DateTime, Object, Module, Class, Range, Enumerable, Symbol, File, Pathname, NilClass, SecureRandom, Kernel].each { |m| seen[m] = :core }
sig = lambda do |ps|
  n = ->(t) { ps.count { |x, _| x == t } }
  "#{n.(:req)}+#{n.(:opt)}#{"*" if n.(:rest) > 0} #{ps.filter_map { |t, k| "#{k}#{t == :key ? "?" : ":"}" if %i[key keyreq].include?(t) }.sort.join(",")}#{" **" if n.(:keyrest) > 0}"
end
out = []
seen.each do |m, kind|
  next unless m.name
  ms = m.public_instance_methods(false).map { |x| ["#", m.instance_method(x)] } + m.singleton_methods(false).map { |x| [".", m.method(x)] }
  ms.each { |s, x| out << "#{m.name}#{s}#{x.name} | #{sig.(x.parameters)}" unless x.name.start_with?("_") || (kind == :core && !x.source_location&.first.to_s.include?("active_support")) }
end
puts out.uniq.sort
