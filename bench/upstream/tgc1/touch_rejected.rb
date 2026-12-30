# the cases that rejected two earlier fixes: a rolled back deferred touch, a touch of a deleted row, a touch after a rolled back update
require_relative "db"
AR.establish_connection(CONF); C = AR.connection
C.drop_table :own_docs, if_exists: true
C.execute "CREATE TABLE own_docs (id bigserial primary key, n int, q int, updated_at timestamp, dbl int GENERATED ALWAYS AS (n * 2) STORED, yr int GENERATED ALWAYS AS (extract(year from updated_at)::int) STORED)"
class OwnDoc < AR; self.table_name = "own_docs"; end
class Ro < AR; self.table_name = "own_docs"; attr_readonly :dbl; end
AR.raise_on_assign_to_attr_readonly = true if AR.respond_to?(:raise_on_assign_to_attr_readonly=)
ActiveRecord.raise_on_assign_to_attr_readonly = true if ActiveRecord.respond_to?(:raise_on_assign_to_attr_readonly=)
def try = yield rescue "#{$!.class}: #{$!.message[0, 60]}"
OLD = Time.utc(2001, 5, 5)
class Boom < OwnDoc; after_touch { raise "boom" }; end
r = Boom.create!(n: 1, updated_at: OLD)
try { AR.transaction { r.touch_later; r.touch } }
puts "deferred touch, then after_touch raises: yr=#{r.yr} changes=#{r.changes.keys} database=#{OwnDoc.find(r.id).yr}"
r = OwnDoc.create!(n: 2, q: 2, updated_at: OLD); OwnDoc.where(id: r.id).update_all(n: 21); r.q = 9
OwnDoc.where(id: r.id).delete_all
puts "touch of a deleted row: #{try { r.touch }.inspect} changes=#{r.changes.except("updated_at")} saved=#{r.saved_changes.keys}"
r = OwnDoc.create!(n: 2, updated_at: OLD)
AR.transaction { r.update!(n: 21); raise ActiveRecord::Rollback }
before = r.changes.keys; OwnDoc.where(id: r.id).delete_all
puts "rolled back update, then touch of the deleted row: before=#{before} #{try { r.touch }.inspect} changes=#{r.changes.keys} saved=#{r.saved_changes.keys}"
r = Ro.create!(n: 2, updated_at: OLD)
u = try { AR.transaction { r.update!(n: 21); raise ActiveRecord::Rollback }; "rolled back" }
Ro.where(id: r.id).update_all(n: 5)
puts "readonly: update #{u}; touch #{try { r.touch }.inspect}"
r = OwnDoc.create!(n: 2, updated_at: OLD); OwnDoc.where(id: r.id).delete_all; r.dbl = 42
puts "touch of a deleted row, generated column assigned: #{try { r.touch }.inspect} changes=#{r.changes.except("updated_at")} saved=#{r.saved_changes.except("updated_at")}"
r = Boom.create!(n: 1, updated_at: OLD)
try { AR.transaction { 2.times { r.touch_later } } }
puts "only deferred, after_touch raises: yr=#{r.yr} changes=#{r.changes.keys} database=#{OwnDoc.find(r.id).yr}"
[[OwnDoc, :touch_later], [OwnDoc, :touch]].each do |k, op|
  r = k.create!(n: 2, updated_at: OLD); k.where(id: r.id).delete_all; r.dbl = 42; r.n = 9
  x = try { AR.transaction { r.public_send(op) } }
  puts "#{op} of a deleted row in a transaction: #{op == :touch ? x.inspect : ""} changes=#{r.changes.slice("dbl", "n")} saved=#{r.saved_changes.slice("dbl", "n")}"
end
