# reads of a new owner's has_many :through that must keep an earlier or explicit load: a build before the ids, strict
# loading, a callback that reloads during the save, and a through record built after a load
src = File.read(File.expand_path("break.rb", __dir__)); eval(src[/\A.*?(?=^puts ActiveRecord)/m])
class Early < ActiveRecord::Base
  self.table_name = "rules"
  after_create { categories.to_a }
  has_many :rule_categories, foreign_key: :rule_id
  has_many :categories, through: :rule_categories
end
puts ActiveRecord.gem_version
READS.each do |name, read|
  try = ->(label, &b) { puts "#{name} #{label}: #{begin; b.call.inspect; rescue => e; e.class; end}" }
  try.("strict loading, build, read, save, to_a") { r = Rule.new; r.strict_loading!; r.categories.build(name: "n"); read.(r.categories); r.save!; r.categories.to_a.size }
  try.("strict loading, <<, read, save, to_a") { r = Rule.new; r.strict_loading!; r.categories << CAT2; read.(r.categories); r.save!; r.categories.to_a.size }
  try.("built and saved, read, save with a callback that loads: join rows") { r = Early.new; c = r.categories.build(name: "n"); c.save!; read.(r.categories); r.save!; rows(:categories, r) }
  try.("to_a, through record built, read, save, to_a") { r = Rule.new; r.categories.to_a; r.rule_categories.build(category: CAT); read.(r.categories); r.save!; r.categories.to_a.map(&:id) }
end
# an explicit load before a build keeps the built record's join row, and strict loading doesn't raise after it
{ to_a: ->(a) { a.to_a }, each: ->(a) { a.each {} }, map: ->(a) { a.map(&:id) }, length: ->(a) { a.length }, none: ->(_) { } }.each do |name, read|
  r = Early.new; read.(r.categories); c = r.categories.build(name: "n"); c.save!; r.save!
  puts "#{name}, build and save, save with a callback that loads: join rows: #{rows(:categories, r)}"
  r = Rule.new; r.strict_loading!; read.(r.categories); r.save!
  puts "strict loading, #{name}, save, to_a: #{(r.categories.to_a.size rescue $!.class)}"
end
r = Rule.new; j = r.rule_categories.build(category: CAT); j.category_id = nil
puts "cleared foreign key: #{[r.categories.map(&:id), j.category].inspect}"
