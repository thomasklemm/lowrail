# three cases from Neon's review: touch of a partial record with a float column, normalizes on a returned value, touch after an in-place change of a readonly attribute
require_relative "db"
AR.establish_connection(CONF); C = AR.connection
ActiveRecord.raise_on_assign_to_attr_readonly = true if ActiveRecord.respond_to?(:raise_on_assign_to_attr_readonly=)
AR.raise_on_assign_to_attr_readonly = true if AR.respond_to?(:raise_on_assign_to_attr_readonly=)
gen = KIND == "pg"
C.create_table(:gen_docs, force: true) do |t|
  t.string :name; t.string :code; t.datetime :updated_at
  if gen
    t.virtual :upper_name, type: :string, as: "upper(name)", stored: true
    t.virtual :half, type: :float, as: "length(name) / 2.0", stored: true
  end
end
class GenDoc < AR; end
class Norm < AR; self.table_name = "gen_docs"; normalizes :upper_name, with: ->(s) { s.downcase }; end if gen
class RoCode < AR; self.table_name = "gen_docs"; attr_readonly :code; end
def try = yield rescue "#{$!.class}: #{$!.message.lines.first.strip[0, 80]}"
if gen
  id = GenDoc.create!(name: "Rails").id
  puts "partial record, float column: touch #{try { GenDoc.select(:id, :name, :updated_at).find(id).touch }.inspect}"
  puts "partial record, float column: update #{try { GenDoc.select(:id, :name, :updated_at).find(id).update!(name: "Ruby!") }.inspect}"
  n = Norm.find(Norm.create!(name: "Rails").id); f = n.upper_name; n.update!(name: "Ruby")
  puts "normalizes: found #{f.inspect}, after update #{n.upper_name.inspect}, found again #{Norm.find(n.id).upper_name.inspect}"
end
r = RoCode.find(RoCode.create!(name: "a", code: "safe").id); r.code << "!"
puts "readonly changed in place: touch #{try { r.touch }.inspect}, changes #{r.changes.keys}, database #{RoCode.find(r.id).code.inspect}"
