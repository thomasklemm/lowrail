# Records in use while a reset changes the column order: old records must read and write their own columns, never a neighbour's.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
C = ActiveRecord::Base.connection
def try = (yield.inspect rescue "#{$!.class} #{$!.message.lines.first.strip}")
{ "drop middle" => ->(t) { C.remove_column(t, :b) }, "drop and add" => ->(t) { C.remove_column(t, :a); C.add_column(t, :d, :string) },
  "rename" => ->(t) { C.rename_column(t, :b, :z) }, "reorder" => ->(t) { C.drop_table(t); C.create_table(t) { |x| x.string :c; x.string :b; x.string :a; x.string :type } } }.each_with_index do |(label, change), i|
  [false, true].each do |sti|
    t = "ts#{i}#{sti}"
    C.create_table(t) { |x| x.string :a; x.string :b; x.string :c; x.string :type }
    k = Object.const_set("K#{i}#{sti.to_s.capitalize}", Class.new(ActiveRecord::Base) { self.table_name = t; def c = super&.upcase })
    m = sti ? Object.const_set("S#{i}", Class.new(k)) : k
    r = m.create!(a: "a1", b: "b1", c: "c1")
    show = ->(w) { puts "#{label} sti=#{sti} #{w}: a=#{try { r.a }} b=#{try { r.b }} c=#{try { r.c }} write c=#{try { r.c = "c2"; r.changes }} d?=#{r.respond_to?(:d)}"; r.restore_attributes }
    change.(t); k.reset_column_information; show.("after reset")
    n = m.new(c: "n"); show.("after new"); puts "  new: c=#{n.c} b?=#{n.respond_to?(:b)} saved=#{try { n.save!; m.find(n.id).c }}"
    k.reset_column_information; k.reset_column_information; show.("after two more resets"); m.new; show.("and new")
  end
end
