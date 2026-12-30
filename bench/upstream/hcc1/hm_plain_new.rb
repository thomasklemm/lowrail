require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define{ create_table(:ps){|t| t.string :name; t.integer :cs_count, default: 0 }; create_table(:cs){|t| t.string :name; t.integer :p_id } }
AB=ActiveRecord::Base; AB.belongs_to_required_by_default=false; $n=0
[nil,:destroy,:delete_all,:nullify].each{|dep| %i[inverse own none].each{|mode|
  $n+=1; n=$n; eval "class P#{n}<AB; self.table_name='ps'; end; class C#{n}<AB; self.table_name='cs'; end"; pc,cc=Object.const_get("P#{n}"),Object.const_get("C#{n}")
  cc.belongs_to(:p,class_name:pc.name,counter_cache:(mode==:inverse ? :cs_count : nil),inverse_of: (mode==:own ? nil : :cs)); pc.has_many(:cs,class_name:cc.name,foreign_key: :p_id,dependent:dep,**(mode==:own ? {counter_cache: :cs_count} : {inverse_of: :p}))
  {persisted:->{[cc.create!(name:"a"),cc.create!(name:"b")]},fresh:->{[cc.new(name:"a"),cc.new(name:"b")]}}.each{|k,f| {assign:->(q,a,b){q.cs=[b]},empty:->(q,a,b){q.cs=[]},delete:->(q,a,b){q.cs.delete(a)},clear:->(q,a,b){q.cs.clear},destroy:->(q,a,b){q.cs.destroy(a)}}.each{|on,o|
    cc.delete_all; pc.delete_all; a,b=f.(); q=pc.new(name:"p",cs:[a]); m0=q.cs_count
    r=begin; o.(q,a,b); m=q.cs_count; q.save!; [m0,m,q.cs_count,q.reload.cs_count,q.cs.map(&:name),cc.order(:name).pluck(:name,:p_id).map{|x,y| [x,!!y]}]; rescue => e; "#{e.class}: #{e.message[0,50]}"; end
    puts "#{dep.inspect} #{mode} #{k} #{on}: #{r.inspect}" } } } }
