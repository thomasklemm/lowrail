# Model macros in a class body before the table exists, and on an abstract class. Prints one line per macro.
require "active_record"
require "active_record/encryption"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
Object.const_set(:Thing, Class.new(ActiveRecord::Base))
MACROS = {
  "attribute" => -> { attribute :a, :string },
  "attribute default" => -> { attribute :a, :string, default: "x" },
  "attribute default proc" => -> { attribute :a, default: -> { "x" } },
  "attribute block" => -> { attribute(:a) { |t| t } rescue raise },
  "attribute + define_attribute_method" => -> { attribute :a, :string; define_attribute_method :a },
  "define_attribute_method" => -> { define_attribute_method :a },
  "undefine_attribute_methods" => -> { undefine_attribute_methods },
  "enum" => -> { enum :status, { a: 0, b: 1 } },
  "enum with attribute" => -> { attribute :status, :integer; enum :status, { a: 0, b: 1 }, default: :a, prefix: true },
  "enum validate" => -> { enum :status, { a: 0 }, validate: true },
  "normalizes" => -> { normalizes :email, with: ->(e) { e.strip } },
  "encrypts" => -> { encrypts :email },
  "encrypts deterministic" => -> { encrypts :email, deterministic: true, downcase: true },
  "serialize" => -> { serialize :prefs, coder: JSON },
  "store" => -> { store :prefs, accessors: [:color], coder: JSON },
  "store_accessor" => -> { store_accessor :prefs, :color },
  "alias_attribute" => -> { alias_attribute :b, :a },
  "alias_attribute then define" => -> { alias_attribute :b, :a; define_attribute_method :a },
  "has_secure_password" => -> { gem_ok = nil; has_secure_password validations: false },
  "has_secure_token" => -> { has_secure_token },
  "has_secure_token on initialize" => -> { has_secure_token :t, on: :initialize },
  "generates_token_for" => -> { generates_token_for(:x, expires_in: 60) { a } },
  "belongs_to" => -> { belongs_to :thing },
  "belongs_to counter touch" => -> { belongs_to :thing, counter_cache: true, touch: true },
  "belongs_to polymorphic" => -> { belongs_to :thing, polymorphic: true },
  "belongs_to composite fk" => -> { belongs_to :thing, foreign_key: [:a, :b] },
  "has_many" => -> { has_many :things, dependent: :destroy },
  "has_many scope" => -> { has_many :things, -> { where(a: 1) } },
  "has_many as" => -> { has_many :things, as: :owner },
  "has_one" => -> { has_one :thing, touch: true },
  "has_many through" => -> { has_many :things; has_many :others, through: :things },
  "habtm" => -> { has_and_belongs_to_many :things },
  "delegated_type" => -> { delegated_type :entry, types: %w[Thing] },
  "accepts_nested_attributes_for" => -> { has_many :things; accepts_nested_attributes_for :things },
  "composed_of" => -> { composed_of :address, mapping: [%w[a a]] },
  "attr_readonly" => -> { attr_readonly :a },
  "ignored_columns" => -> { self.ignored_columns += [:a] },
  "only_columns" => -> { self.only_columns = [:a] },
  "query_constraints" => -> { query_constraints :a, :id },
  "primary_key=" => -> { self.primary_key = :uuid },
  "primary_key= composite" => -> { self.primary_key = [:a, :b] },
  "inheritance_column=" => -> { self.inheritance_column = nil },
  "locking_column=" => -> { self.locking_column = :lv },
  "table_name=" => -> { self.table_name = "xs" },
  "implicit_order_column=" => -> { self.implicit_order_column = :a },
  "counter_cache_column?" => -> { counter_cache_column?("a") },
  "default_scope" => -> { default_scope { where(a: 1) } },
  "scope" => -> { scope :x, -> { where(a: 1) } },
  "scope order" => -> { scope :x, -> { order(:a) }; scope :y, -> { joins(:things) } },
  "validates uniqueness" => -> { validates :a, uniqueness: { scope: :b }, presence: true, length: { maximum: 3 } },
  "validates numericality" => -> { validates_numericality_of :a },
  "validates_associated" => -> { has_many :things; validates_associated :things },
  "attribute_method_suffix" => -> { attribute_method_suffix "_x"; define_method(:attribute_x) { |n| n } },
  "attribute_method_prefix" => -> { attribute_method_prefix "x_" },
  "table_exists?" => -> { table_exists? },
  "store_full_sti_class" => -> { self.store_full_sti_class = false },
  "after_save" => -> { after_save { }; after_commit { } },
  "encrypts + alias" => -> { encrypts :email; alias_attribute :mail, :email },
  "time_zone aware" => -> { self.skip_time_zone_conversion_for_attributes = [:a] },
  "attribute twice" => -> { attribute :a, :string; attribute :a, default: "z" },
  "filter_attributes" => -> { self.filter_attributes = [:a] },
  "param_encoding n/a / to_param" => -> { to_param :a },
  "signed_id" => -> { signed_id_verifier rescue raise },
  "strict_loading" => -> { self.strict_loading_by_default = true },
  "destroy_association_async_job" => -> { destroyed_by_association rescue nil },
  "inspect" => -> { inspect },
  "columns" => -> { column_names },
  "instance_method_already_implemented?" => -> { instance_method_already_implemented?(:a) },
  "dangerous_attribute_method?" => -> { dangerous_attribute_method?(:save) },
  "attribute_method?" => -> { attribute_method?(:a) },
  "attribute_alias?" => -> { attribute_alias?(:a) },
  "unscoped" => -> { unscoped },
  "where lambda built" => -> { where("a = 1") },
  "where hash built" => -> { where(a: 1) },
  "order built" => -> { order(:a) },
  "joins built" => -> { has_many :things; joins(:things) },
  "primary_key" => -> { primary_key },
  "sti_name" => -> { sti_name },
  "finder_needs_type_condition?" => -> { finder_needs_type_condition? },
  "arel_table" => -> { arel_table[:a].eq(1) },
  "reflect" => -> { belongs_to :thing; reflect_on_association(:thing).foreign_key },
  "reflect klass" => -> { belongs_to :thing; reflect_on_association(:thing).klass },
  "reflect join pk" => -> { has_many :things; reflect_on_association(:things).foreign_key },
  "defined_enums" => -> { defined_enums },
  "attribute_types" => -> { attribute_types },
  "new" => -> { new },
}
n = 0
{ "missing table" => false, "abstract" => true, "abstract, then subclass with table" => :sub, "sti subclass of missing" => :sti }.each do |label, kind|
  MACROS.each do |name, body|
    n += 1
    ActiveRecord::Base.connection.execute("CREATE TABLE IF NOT EXISTS real_things (id INTEGER PRIMARY KEY, a VARCHAR, b VARCHAR, email VARCHAR, prefs TEXT, status INTEGER, token VARCHAR, t VARCHAR, password_digest VARCHAR, thing_id INTEGER, thing_type VARCHAR, entry_id INTEGER, entry_type VARCHAR)")
    klass = Object.const_set("M#{n}", Class.new(ActiveRecord::Base))
    klass.abstract_class = true if kind == true || kind == :sub
    target = kind == :sti ? Object.const_set("S#{n}", Class.new(klass)) : klass
    out = begin target.class_exec(&body); "ok"; rescue Exception => e; "#{e.class}: #{e.message.lines.first.strip.gsub(/M\d+|S\d+|m\d+s|s\d+s/, "X")[0, 100]}" end
    if kind == :sub && out == "ok"
      out = begin
        sub = Object.const_set("T#{n}", Class.new(klass)); sub.table_name = "real_things"
        r = sub.new(a: "1"); r.save!(validate: false); r = sub.find(r.id); r.b = "2" unless sub.attribute_alias?("b"); r.save!(validate: false)
        "ok #{r.reload.attributes.except("id", "token", "t").compact}"
      rescue Exception => e then "use #{e.class}: #{e.message.lines.first.strip.gsub(/T\d+|M\d+/, "X")[0, 100]}" end
    end
    puts "#{label} | #{name} | #{out}"
  end
end
