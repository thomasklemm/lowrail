# Two sibling subclasses load at once, and the load of their parent fails for each. Each sibling waits until the other one holds its
# own monitor as well.
require "active_support/all"; require "active_record"; require "tmpdir"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "#{Dir.mktmpdir}/s.sqlite3", pool: 10); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.lease_connection.create_table(:users) { |t| t.string :type; t.string :name }
# load_schema! runs while the model holds its own monitor.
ActiveRecord::ModelSchema::SchemaContext.prepend(Module.new { def load_schema! = (model_class.try(:pause)&.call; super) })
$stdout.sync = true; blocked = 0
200.times do |i|
  %i[Left Right User].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  Object.class_eval "class User < ActiveRecord::Base; self.primary_key = 'id'; end; class Left < User; end; class Right < User; end"
  ActiveRecord::Base.schema_cache.add("users")
  fails = 2
  User.define_singleton_method(:type_for_column) do |c|
    raise "parent failed" if equal?(User) && (fails -= 1) >= 0
    super(c)
  end
  ready = Queue.new; go = Queue.new
  threads = [Left, Right].map do |m|
    m.singleton_class.attr_accessor :pause
    m.pause = -> { m.pause = nil; ready << 1; go.pop }
    Thread.new { m.column_names rescue $!.message }
  end
  2.times { ready.pop }; go.close
  blocked += 1 unless threads.map { _1.join(2) }.all?
  (threads.each { |t| puts t.backtrace.grep(/model_schema.rb/).first(3) }; break) if blocked > 0
end
puts blocked > 0 ? "BLOCKED" : "200 models, no block"
exit!(0)
