# side effects of reading a has_many :through on a new owner: other associations left loaded, strict loading, to_a
src = File.read(File.expand_path("break.rb", __dir__)); eval(src[/\A.*?(?=^puts ActiveRecord)/m])
class RuleCategory; has_many :notes; end
class Category; has_many :notes_c, class_name: "Tag"; end
ActiveRecord::Schema.define { create_table(:notes) { |t| t.integer :rule_category_id }; create_table(:badges) { |t| t.integer :rule_id }; create_table(:stamps) { |t| t.integer :badge_id; t.integer :category_id } }
class Note < ActiveRecord::Base; belongs_to :rule_category; end
class Stamp < ActiveRecord::Base; belongs_to :badge; belongs_to :category; end
class Badge < ActiveRecord::Base; belongs_to :rule; has_one :stamp; has_one :category, through: :stamp; end
class Rule
  has_many :notes, through: :rule_categories
  has_one :badge; has_one :stamp, through: :badge
  has_one :badge_category, through: :stamp, source: :category; has_many :badge_tags, through: :badge_category, source: :tags
end
puts ActiveRecord.gem_version
R = { size: ->(a) { a.size }, empty?: ->(a) { a.empty? }, include?: ->(a) { a.include?(CAT) }, ids: ->(a) { a.proxy_association.ids_reader }, to_a: ->(a) { a.to_a } }
R.each do |n, f|
  f = ->(a) { a.include?(TAG) } if n == :include?
  try = ->(l, &b) { puts "#{n} #{l}: #{begin; b.call.inspect; rescue => e; e.class; end}" }
  try.("tags marks categories") { r = Rule.new; f.(r.tags); r.save!; JOIN[:categories].(r); r.categories.to_a.size }
  try.("tags marks rule_categories") { r = Rule.new; f.(r.tags); r.save!; JOIN[:categories].(r); r.rule_categories.to_a.size }
  try.("badge_tags marks stamp") { r = Rule.new; f.(r.badge_tags); r.save!; b = Badge.create!(rule_id: r.id); Stamp.create!(badge_id: b.id, category: CAT); [r.badge_category&.id, r.stamp&.id.nil?, r.badge&.id.nil?] }
  try.("notes marks built rule_category.notes") { r = Rule.new; rc = r.rule_categories.build(category: CAT); (n == :include? ? r.notes.include?(Note.new) : f.(r.notes)); r.save!; Note.insert_all([{ rule_category_id: rc.id }]); [rc.notes.to_a.size, r.notes.to_a.size] }
  try.("strict_loading owner") { r = Rule.new; r.strict_loading!; (n == :include? ? r.categories.include?(CAT) : f.(r.categories)); r.save!; r.categories.to_a.size }
  try.("identity") { r = Rule.new; r.categories.load_target.equal?(r.categories.proxy_association.target) }
end
