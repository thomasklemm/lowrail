require 'active_record'
require 'active_record/schema_dumper'
require 'tempfile'
require 'stringio'
v = ARGV.fetch(0)
raise unless %w[base tpg].include?(v)
ar = ActiveRecord::Base
ar.establish_connection(adapter: 'postgresql', username: 'user', host: '/var/run/postgresql', database: "review_astra_#{v}")
pool = ActiveRecord::ConnectionAdapters::RactorConnectionHandler.instance.retrieve_connection_pool('ActiveRecord::Base')
pool.with_connection do |c|
  p c.class
  c.transaction do
    c.execute('CREATE TABLE orders (id serial PRIMARY KEY, permanent text); CREATE TEMP TABLE orders (tid serial PRIMARY KEY, extra text); CREATE INDEX tmp_idx ON pg_temp.orders (extra)')
    p [c.columns('orders').map(&:name), c.primary_key('orders'), c.indexes('orders').map(&:name)]
    begin
      s = StringIO.new
      ActiveRecord::SchemaDumper.dump(pool,s)
      puts s.string.lines.grep(/create_table|permanent|extra|tmp_idx/)
    rescue => e
      puts [e.class,e.message.lines.first,e.backtrace.first]
    end
    begin
      f = File.join(__dir__, "proxy-#{v}.yml")
      pool.schema_cache.dump_to(f)
      y = YAML.unsafe_load_file(f)
      p [y.instance_variable_get(:@columns)['orders'].map(&:name), y.instance_variable_get(:@primary_keys)['orders'],y.instance_variable_get(:@indexes)['orders'].map(&:name)]
    rescue => e
      puts [e.class,e.message.lines.first,e.backtrace.first]
    end
    raise ActiveRecord::Rollback
  end
end
