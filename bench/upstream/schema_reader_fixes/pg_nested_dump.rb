require 'active_record'
require 'active_record/schema_dumper'
require 'stringio'
require 'fileutils'
require 'tempfile'
V = ARGV.fetch(0)
raise unless %w[base tpg r81].include?(V)
AR = ActiveRecord::Base
AR.establish_connection(adapter: 'postgresql', username: 'user', host: '/var/run/postgresql', database: "review_astra_#{V}")
C = AR.lease_connection
class Order < AR; end
def out(key)
  p [key, yield]
rescue => e
  p [key,e.class,e.message.lines.first.strip]
end
def dump
  s = StringIO.new
  ActiveRecord::SchemaDumper.dump(AR.connection_pool,s)
  s.string
end
def cache(tag)
  file = File.join(__dir__, "#{V}_#{tag}.yml")
  AR.connection_pool.schema_cache.dump_to(file)
  y = YAML.unsafe_load_file(file)
  [y.instance_variable_get(:@columns)['orders']&.map(&:name), y.instance_variable_get(:@primary_keys)['orders'],y.instance_variable_get(:@indexes)['orders']&.map(&:name)]
end
def nest(mode)
  called = false
  cb = ->(*args) {
    next if called || !args.last[:sql].include?('pg_attribute a')
    called = true
    case mode
    when :dump then dump
    when :cache then cache('inner')
    when :fail then C.execute('SELECT 1 / 0')
    end
  }
  result = ActiveSupport::Notifications.subscribed(cb,'sql.active_record') { yield }
  [called,result]
end
def schema
  dump.lines.grep(/create_table "orders"|Could not dump|^#   |t.index|extra|permanent/).map(&:strip)
end
def test
  C.transaction do
    yield
    raise ActiveRecord::Rollback
  end
end
test do
  C.create_table(:orders) { |t| t.string :permanent, index: true }
  C.create_table(:orders, temporary: true) { |t| t.string :extra }
  Order.reset_column_information
  out(:create) { Order.create!(extra:'x').attributes }
  C.create_table(:codes, temporary: true,primary_key: :code) { |t| t.string :name, index: true }
  out(:codes) { [C.primary_key(:codes),C.columns(:codes).map(&:name),C.indexes(:codes).map(&:name)] }
  C.execute('DROP TABLE pg_temp.orders; CREATE TEMP TABLE orders (tid serial PRIMARY KEY, extra text CHECK (extra IS NOT NULL)); CREATE INDEX tmp_i ON pg_temp.orders (extra)')
  out(:hidden) { [C.primary_key(:orders),C.columns(:orders).map(&:name),C.indexes(:orders).map(&:name),C.check_constraints(:orders).map(&:name)] }
  out(:schema) { schema }
  out(:cache) { cache('outer') }
  unless V == 'r81'
    [:dump,:cache,:fail].each do |mode|
      [:dump,:cache].each do |outer|
        C.execute('SAVEPOINT sp')
        out([mode,outer]) { nest(mode) { outer == :cache ? cache('outer') : schema } }
        C.execute('ROLLBACK TO SAVEPOINT sp')
        out(:after) { [C.primary_key('orders'),C.select_value('SHOW search_path')] }
      end
    end
    C.schema_search_path='pg_temp, public'
    out(:explicit) { [C.current_schemas,C.tables.sort,C.primary_key(:codes),C.data_sources.sort,cache('explicit'),schema] }
  end
end
test do
  C.execute('CREATE TABLE before_rename (id serial PRIMARY KEY, title text); CREATE INDEX index_before_rename_on_title ON before_rename (title); CREATE TEMP TABLE after_rename (id int PRIMARY KEY, title text); CREATE INDEX index_before_rename_on_title ON pg_temp.after_rename (title)')
  out(:rename) { C.rename_table(:before_rename,:after_rename); C.select_rows("SELECT n.nspname='public', c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE c.relname LIKE 'index_%_on_title' ORDER BY 1,2") }
end
test do
  C.execute('CREATE TABLE before_rename (id serial PRIMARY KEY, title text); CREATE INDEX index_before_rename_on_title ON before_rename (title); CREATE TEMP TABLE after_rename (id int PRIMARY KEY)')
  out(:rename_simple) { C.rename_table(:before_rename,:after_rename); C.indexes('public.after_rename').map(&:name) }
end
test do
  C.execute('CREATE TABLE orders (id int PRIMARY KEY, title text); CREATE INDEX orders_title ON orders (title); CREATE TEMP TABLE orders (id int PRIMARY KEY)')
  out(:drop_index) { C.remove_index(:orders, name:'public.orders_title',if_exists:true); C.indexes('public.orders').map(&:name) }
end
test do
  C.execute('CREATE TEMP TABLE orders (id int PRIMARY KEY, title text); CREATE INDEX orders_title ON orders (title); CREATE TABLE books (title text); CREATE INDEX orders_title ON public.books (title)')
  out(:drop_index_different) { C.remove_index(:orders, name:'public.orders_title',if_exists:true); C.indexes('public.books').map(&:name) }
end
