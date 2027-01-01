require 'active_record'
require 'sqlite3'
require 'active_record/migration'
AR = ActiveRecord::Base
ActiveRecord::Migration.verbose = false
$sql = []
ActiveSupport::Notifications.subscribe('sql.active_record') do |_,_,_,_,p|
  $sql << p[:sql].sub(/\A\s*WITH .*/m,'WITH').split.first
end
def db
  AR.remove_connection rescue nil
  AR.establish_connection(adapter:'sqlite3', database:':memory:', timeout:10)
  c=AR.lease_connection
  c.execute('pragma foreign_keys=on')
  raise unless c.select_value('pragma foreign_keys')==1
  c
end
def status
  yield
  :ok
rescue => e
  [e.class.to_s, e.message.lines.reject{|x| x.strip.empty?}.last.chomp[0,95]]
end
def report(label)
  $sql.clear
  ret=yield
  p [label,ret,$sql.size,$sql.join(' ')]
end
def setup(where, idx=true, strict=false)
  c=db
  c.execute("attach ':memory:' as archive") if where=='archive'
  c.execute('create table marker(x int)')
  c.execute("create table #{where}.orders(id integer primary key, name text)#{' STRICT' if strict}")
  c.execute("insert into orders values(1,'kept')")
  c.execute("create index #{where}.index_orders_on_name on orders(name)") if idx
  c.execute("create table #{where}.refs(id integer primary key, o integer references orders(id))")
  c.execute('insert into refs values(2,1)')
  c
end
def action(c,op)
  case op
  when :table then c.rename_table(:orders,:purchases)
  when :column then c.rename_column(:orders,:name,:title)
  when :remove then c.remove_index(:orders,:name)
  when :remove_named then c.remove_index(:orders,name:'index_orders_on_name')
  when :remove_if then c.remove_index(:orders,name:'index_orders_on_name',if_exists:true)
  end
end
def state(c,where)
  t=c.select_value("select name from #{where}.sqlite_master where name in ('orders','purchases')")
  [t, (c.select_all("select * from #{where}.#{t}").columns if t), (c.select_rows("select * from #{where}.#{t}") if t),c.select_values("select name from #{where}.sqlite_master where type='index'"),c.select_rows("pragma #{where}.foreign_key_check"),c.select_rows('select * from marker')]
end
%w[main temp archive].each do |where|
  [:table,:column,:remove,:remove_named,:remove_if].each do |op|
    modes = [:table,:column].include?(op) ? [:outside,:unindexed,:strict,:inner,:outer_rollback,:nonjoin,:migration,:disabled,:migration_rescue,:disabled_rescue,:collision] : [:outside]
    modes.each do |mode|
      c=setup(where,mode!=:unindexed,mode==:strict)
      if mode==:collision
        wanted=op==:table ? 'index_purchases_on_name' : 'index_orders_on_title'
        c.execute("create index #{wanted} on marker(x)")
      end
      label=[where,op,mode]
      report(label) do
        case mode
        when :inner,:outer_rollback,:nonjoin
          result=nil
          tx=status do
            c.transaction(joinable:mode!=:nonjoin) do
              c.execute('insert into marker values(42)')
              result=status { action(c,op) }
              raise ActiveRecord::Rollback if mode==:outer_rollback
            end
          end
          [result,tx]
        when :migration,:disabled,:migration_rescue,:disabled_rescue
          klass=Class.new(ActiveRecord::Migration[8.1]) do
            disable_ddl_transaction! if mode.to_s.start_with?('disabled')
            define_method(:up) do
              execute('insert into marker values(42)')
              begin
                op == :table ? rename_table(:orders,:purchases) : rename_column(:orders,:name,:title)
              rescue ActiveRecord::StatementInvalid => e
                raise unless mode.to_s.end_with?('rescue')
                $caught=e.message.lines.first.chomp
              end
            end
          end
          $caught=nil
          result=status { ActiveRecord::Migrator.new(:up,[klass.new('RenameStuff',1)],c.pool.schema_migration,c.pool.internal_metadata).migrate }
          [result,$caught,c.select_values('select version from schema_migrations')]
        else status { action(c,op) }
        end
      end
      p [label,state(c,where)]
    end
  end
end
%w[main temp archive].each do |where|
  [:table,:column].each do |op|
    c=db
    c.execute("attach ':memory:' as archive") if where=='archive'
    c.execute("create virtual table #{where}.orders using fts5(name)")
    c.execute("insert into orders values ('keep')")
    p [:fts,where,op,status { action(c,op) },c.select_values("select name from #{where}.sqlite_master where name in ('orders','purchases')")]
  end
end
%w[main temp archive].each do |d|
  c=db
  c.execute("attach ':memory:' as archive") if d=='archive'
  c.execute("create table #{d}.items(id int)")
  c.execute('create table people(name text)')
  c.execute("create unique index \"#{d}\" on people(name)")
  p [:nil,d,status{c.remove_index(:items,name:nil)},c.select_values("SELECT name FROM main.sqlite_master WHERE type='index'")]
end
%w[missing main].each do |name|
  c=db
  c.execute('create table main(id int)')
  c.execute('create index ix on main(id)')
  p [:missing,name,status{c.remove_index(name, name:'ix')},c.select_values("SELECT name FROM main.sqlite_master WHERE type='index'")]
end
%w[temp main].each do |other|
  c=db
  c.execute("create table #{other}.É(id integer primary key, x text, CONSTRAINT other CHECK (id < 20))")
  c.execute('create table main.é(id integer primary key, x text, CONSTRAINT saved CHECK (id > 0))')
  c.execute("insert into main.é values(1,'kept')")
  cmp=Object.new
  def cmp.compare(a,b) = a.downcase <=> b.downcase
  c.raw_connection.collation('NOCASE',cmp)
  p [:nocase,other,c.check_constraints('é').map(&:name),status{c.change_column_default('é',:x,'new')},c.select_value("select sql from main.sqlite_master where name='é'"),status{c.execute("insert into main.é values(-1,'bad')")}]
end
