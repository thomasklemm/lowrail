# A mapping kept from a class body that ran while the schema couldn't be read, compared with the plain Hash.
# Each read runs while the table is still missing and again once it exists. Raising is fine, a different value is not.
# usage, on a Rails checkout with the PendingMapping prototype (pending_mapping.patch):
#   BUNDLE_GEMFILE=<rails>/Gemfile bundle exec ruby pending_probe.rb
require "active_record"
require "action_view"
require "json"
require "yaml"
ActiveRecord.enum_array_uses_column_type = true
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
VIEW = ActionView::Base.empty
def splat(**options) = options
def model(table = "users", &body) = Class.new(ActiveRecord::Base) { self.table_name = table; def self.name = "Model"; class_eval(&body) }

READS = {
  "keys" => ->(h) { h.keys }, "key?" => ->(h) { [h.key?(:admin), h.include?("x")] }, "size" => ->(h) { h.size },
  "values" => ->(h) { h.values }, "[]" => ->(h) { h[:admin] }, "map" => ->(h) { h.map { |k, v| [k, v] } },
  "to_a" => ->(h) { h.to_a }, "[*h]" => ->(h) { [*h] }, "Array(h)" => ->(h) { Array(h) }, "to_h" => ->(h) { h.to_h },
  "merge" => ->(h) { h.merge("x" => 9) }, "invert" => ->(h) { h.invert }, "dup" => ->(h) { h.dup.to_a },
  "{}.merge(h)" => ->(h) { {}.merge(h) }, "{}.update(h)" => ->(h) { {}.update(h) }, "{}.replace(h)" => ->(h) { {}.replace(h) },
  "{ **h }" => ->(h) { { **h } }, "call(**h.symbolize_keys)" => ->(h) { splat(**h.symbolize_keys) },
  "Hash[h]" => ->(h) { Hash[h] }, "Hash(h)" => ->(h) { Hash(h).to_a }, "HWIA.new(h)" => ->(h) { ActiveSupport::HashWithIndifferentAccess.new(h) },
  "h == plain" => ->(h) { h == PLAIN }, "plain == h" => ->(h) { PLAIN == h }, "[plain] == [h]" => ->(h) { [PLAIN] == [h] },
  "plain.eql?(h)" => ->(h) { PLAIN.eql?(h) }, "plain >= h" => ->(h) { PLAIN >= h }, "{ plain => 1 }[h]" => ->(h) { { PLAIN => 1 }[h] },
  "to_json" => ->(h) { h.to_json }, "{ a: h }.to_json" => ->(h) { { a: h }.to_json }, "JSON.generate(h)" => ->(h) { JSON.generate(h) },
  "JSON.generate(a: h)" => ->(h) { JSON.generate({ a: h }) }, "YAML.dump(h)" => ->(h) { YAML.unsafe_load(YAML.dump(h)).to_a },
  "Marshal" => ->(h) { Marshal.load(Marshal.dump(h)).to_a }, "to_s" => ->(h) { "#{h}" }, "frozen?" => ->(h) { h.frozen? },
  "options_for_select" => ->(h) { VIEW.options_for_select(h) }, "to_query" => ->(h) { { a: h }.to_query },
  "is_a?(Hash)" => ->(h) { h.is_a?(Hash) }, "Hash === h" => ->(h) { Hash === h }, "in Hash" => ->(h) { (h in Hash) },
  "case when Hash then keys" => ->(h) { case h when Hash then h.keys else [h].map(&:class).map(&:name) end },
  "in { admin: }" => ->(h) { (h.symbolize_keys in { admin: }) }, "Array.wrap(h)" => ->(h) { Array.wrap(h).first.to_a },
  "{ a: h }.deep_symbolize_keys" => ->(h) { { a: h }.deep_symbolize_keys[:a].to_h { |k, v| [k, v] } },
  "{ a: h }.deep_transform_values" => ->(h) { { a: h }.deep_transform_values(&:to_s)[:a].then { |v| v.respond_to?(:to_a) ? v.to_a : v } },
  "{ a: {} }.deep_merge(a: h)" => ->(h) { { a: { "x" => 1 } }.deep_merge({ a: h })[:a].to_a },
  "{ a: h }.with_indifferent_access" => ->(h) { { a: h }.with_indifferent_access[:a].class.name },
  "extract_options!" => ->(h) { [1, h].extract_options!.to_a },
  "inclusion: { in: h }" => ->(h) { k = model { attribute :x, :string; validates :x, inclusion: { in: h } }; [k.new(x: "admin").valid?, k.new(x: "no").valid?] },
  "inclusion: { in: h.values }" => ->(h) { k = model { attribute :x, :string; validates :x, inclusion: { in: h.values } }; k.new(x: "admin").valid? },
  "inclusion: h" => ->(h) { model { validates :role, inclusion: h } rescue "#{$!.class}" },
  "enum :role, h" => ->(h) { model { enum :role, h }.roles },
  "where(role: h)" => ->(h) { model { }.where(role: h).to_sql }, "where(h)" => ->(h) { model { }.where(h).to_sql },
  "Ractor.make_shareable" => ->(h) { Ractor.shareable?(Ractor.make_shareable(h)) },
}
attempt = ->(read, h) { read.(h).inspect rescue "raises #{$!.class}: #{$!.message.lines.first.to_s.chomp[0, 70]}" }

%i[string integer].each do |type|
  ActiveRecord::Base.connection.drop_table(:users, if_exists: true)
  kept = READS.transform_values { model { enum :role, [:member, :admin] }.roles }
  raise "not pending" if Hash === kept.values.first
  Object.send(:remove_const, :PLAIN) if defined?(PLAIN)
  PLAIN = (type == :string ? { "member" => "member", "admin" => "admin" } : { "member" => 0, "admin" => 1 }).with_indifferent_access.freeze
  before = READS.to_h { |label, read| [label, attempt.(read, kept[label])] }
  ActiveRecord::Schema.define { create_table(:users) { |t| t.public_send(type, :role) } }
  after = READS.to_h { |label, read| [label, attempt.(read, kept[label])] }
  plain = READS.to_h { |label, read| [label, attempt.(read, PLAIN)] }
  puts "== #{type}"
  { "table missing" => before, "table created later" => after }.each do |phase, results|
    raised, rest = READS.keys.reject { results[_1] == plain[_1] }.partition { results[_1].start_with?("raises") }
    puts "#{phase}: #{READS.size - raised.size - rest.size} right, #{raised.size} raise, #{rest.size} silently different"
    rest.each { |l| puts "  SILENT #{l}: plain #{plain[l][0, 90]} | pending #{results[l][0, 90]}" }
    raised.each { |l| puts "  raises #{l}: #{results[l]}" } if phase != "table missing"
  end
end
