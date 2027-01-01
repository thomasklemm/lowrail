require 'active_record'
require 'sqlite3'
AR=ActiveRecord::Base
AR.establish_connection(adapter:'sqlite3',database:':memory:',extensions:[File.join(__dir__,'icu.so')])
c=AR.lease_connection
if ARGV.include?('both')
  def c.resolved_tables(...)
    super.sub('m.folded_name = lower(n.table_name)', 'm.folded_name = lower(n.table_name) AND m.name = n.table_name COLLATE NOCASE')
  end
end
p c.select_rows("select lower('É'), lower('ITEMS')")
c.execute('create table É(id integer primary key, x text, CONSTRAINT other CHECK (id < 20))')
c.execute('create table é(id integer primary key, x text, CONSTRAINT saved CHECK (id > 0))')
c.execute("insert into é values(1,'kept')")
p c.check_constraints('é').map(&:name)
c.change_column_default('é',:x,'new')
p c.select_value("select sql from main.sqlite_master where name='é'")
begin
  c.execute("insert into é values(-1,'bad')")
  p c.select_rows('select * from é')
rescue => e
  p e.message.lines.first
end
