# Macros called on a model that already has a record, whose reader and writer call super. Prints what the old record still can do.
require "active_record"
require "active_record/encryption"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32, support_unencrypted_data: true)
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:profiles) { |t| t.string :bio; t.string :email; t.integer :status; t.integer :comments_count, default: 0; t.text :data; t.string :token; t.integer :profile_id; t.string :type }
end
$n = 0
MACROS = {
  "nothing" => proc { },
  "attribute" => proc { attribute :extra, :string }, "attribute existing" => proc { attribute :email, :string, default: "d" },
  "enum" => proc { enum :status, { a: 0, b: 1 } }, "normalizes" => proc { normalizes :email, with: ->(e) { e.strip } },
  "encrypts" => proc { encrypts :email }, "serialize" => proc { serialize :data, coder: JSON }, "store" => proc { store :data, accessors: [:x], coder: JSON },
  "store_accessor" => proc { store_accessor :data, :y }, "alias_attribute" => proc { alias_attribute :mail, :email },
  "attr_readonly" => proc { attr_readonly :email }, "has_secure_token" => proc { has_secure_token },
  "belongs_to" => proc { belongs_to :parent, class_name: name, foreign_key: :profile_id, optional: true },
  "has_many" => proc { has_many :children, class_name: name, foreign_key: :profile_id },
  "attribute_method_suffix" => proc { define_method(:attribute_zz) { |n| n }; private :attribute_zz; attribute_method_suffix "_zz" },
  "locking_column=" => proc { self.locking_column = :lv }, "ignored_columns=" => proc { self.ignored_columns = [:token] },
  "primary_key=" => proc { self.primary_key = :id }, "inheritance_column=" => proc { self.inheritance_column = :kind },
  "table_name= same" => proc { self.table_name = "profiles" }, "reset_column_information" => proc { reset_column_information },
  "define_attribute_method" => proc { define_attribute_method :email }, "counter caching child class loads" => proc { c = self; Object.const_set("Child#{$n}", Class.new(ActiveRecord::Base) { self.table_name = "profiles"; belongs_to :parent, class_name: c.name, foreign_key: :profile_id, counter_cache: :comments_count, optional: true }) },
  "delegated_type" => proc { delegated_type :entry, types: %w[Profile] }, "subclass" => proc { Object.const_set("Sub#{$n}", Class.new(self)) },
  "accepts_nested" => proc { has_many :kids, class_name: name, foreign_key: :profile_id; accepts_nested_attributes_for :kids },
  "has_one touch" => proc { has_one :kid, class_name: name, foreign_key: :profile_id, touch: true }, "attribute_types" => proc { attribute_types },
  "skip_time_zone" => proc { self.skip_time_zone_conversion_for_attributes = [:bio] },
}
[true, false].each do |sub|
  MACROS.each do |name, body|
    $n += 1
    base = Object.const_set("Profile#{$n}", Class.new(ActiveRecord::Base) { self.table_name = "profiles"; self.inheritance_column = nil
      def bio = super&.upcase
      def bio=(v); super(v&.strip); end
      def bio? = super
      def bio_was = super })
    klass = sub ? Object.const_set("PSub#{$n}", Class.new(base) { def email = super&.downcase }) : base
    record = klass.create!(bio: " x", email: "E")
    r = begin base.class_eval(&body); "ok"; rescue => e; "#{e.class}" end
    try = ->(l, &b) { "#{l}=#{begin b.call.inspect; rescue NoMethodError, StandardError => e; "#{e.class} #{e.message.lines.first.gsub(/\d+/, "N")[0, 70]}" end}" }
    puts [name, sub ? "subclass" : "class", r, try.("bio") { record.bio }, try.("bio=") { record.bio = " y"; record.bio }, try.("bio?") { record.bio? }, try.("bio_was") { record.bio_was }, try.("email") { record.email }, try.("changed") { record.bio_changed? }, try.("respond") { record.respond_to?(:bio_before_type_cast) }, try.("method") { record.method(:email).call }].join(" | ")
  end
end
