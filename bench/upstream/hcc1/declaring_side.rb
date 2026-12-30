require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:os) { |t| t.integer :cs_count, default: 0 }
  create_table(:cs) { |t| t.integer :o_id; t.string :n }
end
class C < ActiveRecord::Base; self.table_name = "cs"; end
def mk(name, dep, side)
  c = Class.new(C) { define_singleton_method(:name) { "C#{name}" } }
  Object.const_set("C#{name}", c)
  o = Class.new(ActiveRecord::Base) { self.table_name = "os"; define_singleton_method(:name) { "O#{name}" } }
  Object.const_set("O#{name}", o)
  hm = { class_name: "C#{name}", foreign_key: :o_id, inverse_of: :o }
  hm[:dependent] = dep if dep
  hm[:counter_cache] = :cs_count if side != :bt
  c.belongs_to :o, class_name: "O#{name}", optional: true, **(side == :hm ? {} : { counter_cache: :cs_count })
  o.has_many :cs, **hm
  [o, c]
end
i = 0
OPS = {
  build: ->(o, c, s) { o.cs.build(n: "a") },
  assign2: ->(o, c, s) { o.cs = [c.new(n: "a"), c.new(n: "b")] },
  build_assign: ->(o, c, s) { o.cs.build(n: "a"); o.cs = [c.new(n: "b")] },
  build_delete: ->(o, c, s) { a = o.cs.build(n: "a"); o.cs.delete(a) },
  build_clear: ->(o, c, s) { o.cs.build(n: "a"); o.cs.clear },
  saved_assign: ->(o, c, s) { o.cs = [s] },
  saved_swap: ->(o, c, s) { o.cs = [s]; o.cs = [c.new(n: "b")] },
  saved_delete: ->(o, c, s) { o.cs = [s]; o.cs.delete(s) },
  saved_clear: ->(o, c, s) { o.cs = [s]; o.cs.clear },
}
[:bt, :hm, :both].product([nil, :destroy, :delete_all]).each do |side, dep|
  o, c = mk("#{side}#{dep}#{i += 1}".capitalize, dep, side)
  OPS.each do |n, op|
    r = begin
      s = c.create!(n: "s"); x = o.new; op.(x, c, s); before = x.cs_count; x.save!
      "unsaved=#{before} mem=#{x.cs_count} db=#{o.find(x.id).cs_count} rows=#{c.where(o_id: x.id).count}"
    rescue => e then "#{e.class}: #{e.message[0, 50]}" end
    puts "#{side} dep=#{dep.inspect} #{n}: #{r}"
  end
end
