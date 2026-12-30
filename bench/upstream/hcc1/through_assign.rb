require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define do
  create_table(:ps){|t| t.string :name; t.integer :js_count, default: 0 }; create_table(:ts){|t| t.string :name; t.integer :js_count, default: 0 }; create_table(:js){|t| t.integer :p_id; t.integer :t_id }
end
AB=ActiveRecord::Base; AB.belongs_to_required_by_default=false
$n=0
def mk(dep,cc,tcc)
  $n+=1; n=$n
  eval "class T#{n}<AB; self.table_name='ts'; end; class P#{n}<AB; self.table_name='ps'; end; class J#{n}<AB; self.table_name='js'; end"
  pc,tc,jc=%w[P T J].map{Object.const_get("#{_1}#{n}")}
  jc.belongs_to :p, class_name: pc.name, counter_cache: (cc ? :js_count : nil), inverse_of: :js; jc.belongs_to :t, class_name: tc.name, counter_cache: (tcc ? :js_count : nil)
  pc.has_many :js, class_name: jc.name, foreign_key: :p_id, dependent: dep, inverse_of: :p; pc.has_many :ts, through: :js, source: :t
  [pc,tc,jc]
end
OPS={assign:->(q,a,b){q.ts=[b]},assign_empty:->(q,a,b){q.ts=[]},ids:->(q,a,b){q.t_ids=[b.id]},delete:->(q,a,b){q.ts.delete(a)},destroy:->(q,a,b){q.ts.destroy(a)},clear:->(q,a,b){q.ts.clear},delete_all:->(q,a,b){q.ts.delete_all},reassign_same:->(q,a,b){q.ts=[a,b]}}
SET={built:->(q,a){q.js.build(t:a)},built_id:->(q,a){q.js.build(t_id:a.id)},pushed:->(q,a){q.ts<<a},attr:->(q,a){q.ts=[a]}}
[nil,:destroy,:delete_all,:nullify].each{|dep| [[false,false],[true,false],[false,true]].each{|cc,tcc| pc,tc,jc=mk(dep,cc,tcc)
 SET.each{|sn,s| OPS.each{|on,o| jc.delete_all; tc.delete_all; pc.delete_all; a=tc.create!(id:1,name:"a"); b=tc.create!(id:2,name:"b"); q=pc.new(name:"p"); s.(q,a)
  r=begin; o.(q,a,b); x=q.ts.map(&:name); q.save!; [x,jc.order(:id).pluck(:t_id),q.reload.js_count,tc.order(:id).pluck(:js_count)]; rescue => e; "#{e.class}: #{e.message[0,70]}"; end
  puts "dep=#{dep.inspect} cc=#{cc} tcc=#{tcc} #{sn} #{on}: #{r.inspect}" } } } }
