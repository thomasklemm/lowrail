require 'active_record'
require 'sqlite3'
AR=ActiveRecord::Base
[:immediate,:readonly,:manual,:free].each do |mode|
  %w[main temp].each do |db|
    [:table,:column,:remove].each do |op|
      path=File.join(__dir__,"unrelated-#{Process.pid}-#{mode}-#{db}-#{op}.sqlite3")
      other=SQLite3::Database.new(path)
      other.execute('create table unrelated(x int)')
      AR.remove_connection rescue nil
      AR.establish_connection(adapter:'sqlite3',database:':memory:',timeout:5)
      c=AR.lease_connection
      c.execute("create table #{db}.orders(id integer primary key, name text)")
      c.execute("create index #{db}.ix on orders(name)") if op==:remove
      c.execute("attach '#{mode==:readonly ? "file:#{path}?mode=ro" : path}' as archive") unless mode==:free
      c.execute('BEGIN') if mode==:manual
      other.execute('begin immediate') if mode==:immediate
      begin
        case op
        when :table then c.rename_table(:orders,:purchases)
        when :column then c.rename_column(:orders,:name,:title)
        when :remove then c.remove_index(:orders,name:'ix')
        end
        outcome=:ok
      rescue => e
        outcome=[e.class,e.message.lines.first.chomp]
      end
      c.execute('COMMIT') if mode==:manual && c.raw_connection.transaction_active?
      other.close
      p [mode,db,op,outcome,c.select_values("select sql from #{db}.sqlite_master where name in ('orders','purchases','ix')")]
    end
  end
end
