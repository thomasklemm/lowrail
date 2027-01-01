# frozen_string_literal: true

# Run against main and the mapping branch. Pass "keep" for the offline and reload checks.
require "active_record"
require "active_job"
require "active_support/message_pack"
require "action_view"
require "json"
require "ractor/dispatch"
require "tmpdir"

def attempt
  yield
rescue StandardError => e
  e.class.name
end

ActiveRecord.enum_array_uses_column_type = true
ActiveRecord.deprecator.silenced = true
ActiveSupport::Ractors.unshareable_proc_action = :raise

if ARGV.first == "keep"
  class Offline < ActiveRecord::Base
    self.table_name = "users"
    enum :role, [:member, :admin]
    ROLES = roles.freeze
    OTHER = defined_enums["role"]
    validates :role, inclusion: { in: ROLES }
  end

  h = Offline::ROLES
  raise unless Ractor.shareable?(h) && Ractor.shareable?(Offline::OTHER)
  raise unless Ractor.new { Offline::ROLES.each_key.to_a }.value == %w[member admin]
  p no_pool: [h.keys, h.key?(:admin), attempt { h[:admin] }]
end

Dir.mktmpdir do |dir|
  ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "#{dir}/test.db")
  c = ActiveRecord::Base.lease_connection
  c.create_table(:users) { |t| t.string :role; t.integer :level }
  if h
    raise unless Ractor.new { Offline::ROLES[:admin] }.value == "admin"
    record = Offline.new(role: :admin)
    raise unless record.valid? && Ractor.new(record) { |r| r.valid? }.value
    snapshot = h.to_hash
    dump = Marshal.dump(h)
    lookup = { h => :found }
    c.change_column :users, :role, :integer
    Offline.reset_column_information
    raise unless [h, Offline::OTHER].all? { |m| m[:admin] == 1 && m.each_key { }[:admin] == 1 }
    raise unless snapshot[:admin] == "admin"
    raise unless Marshal.load(dump)[:admin] == "admin"
    p reloaded: [h[:admin], snapshot[:admin]], as_hash_key: lookup[h]
    c.change_column :users, :role, :string
    Offline.reset_column_information
    raise unless h[:admin] == "admin"
  end

  class User < ActiveRecord::Base
    enum :role, [:member, :admin]
    enum :level, [:low, :high]
  end
  User.load_schema
  p worker: Ractor.new {
    [attempt { User.roles.keys }, attempt { User.defined_enums.keys }]
  }.value
  [User.roles, User.levels].each do |mapping|
    p class_check: Hash === mapping, nested: { x: { "old" => 9 } }.deep_merge(x: mapping)[:x].to_a,
      options: [mapping].extract_options!.to_a, keys: { x: mapping }.deep_symbolize_keys[:x].keys
  end
  [User.roles, User.roles.to_hash].each do |m|
    p data: ActionView::Base.empty.tag.div(data: m),
      job: attempt { ActiveJob::Arguments.deserialize(ActiveJob::Arguments.serialize([m])) },
      pack: attempt { ActiveSupport::MessagePack.load(ActiveSupport::MessagePack.dump(m)) }
  end

  pending = { "member" => 0, "admin" => 1 }.with_indifferent_access
  copy = { **pending }
  scalar = pending[:admin]
  pending.replace(User.roles.to_hash)
  p completed: [pending[:admin], copy["admin"], scalar], frozen: attempt { pending.freeze.replace({}) }

  delayed = Data.define(:model, :name, :label) do
    def id_for_database = model.type_for_attribute(name).serialize(label)
    def ==(other) = id_for_database == other
    def hash = id_for_database.hash
    def eql?(other) = id_for_database.eql?(other)
    def to_str = id_for_database.to_str
    def to_int = id_for_database.to_int
  end
  user = User.create!(role: :admin, level: :high)
  [[:role, :admin, "admin"], [:level, :high, 1]].each do |name, label, expected|
    value = { label => delayed.new(User, name.to_s, label) }.freeze.fetch(label)
    raise unless User.where("#{name} = ?", value).sole == user && value == expected
    p delayed: name, type: expected.class === value, lookup: { expected => :found }[value],
      reverse_lookup: { value => :found }[expected], pattern: (value in String | Integer)
  end

  explicit = Class.new(ActiveRecord::Base) do
    self.table_name = "missing"
    attribute :role, :string
    enum :role, [:member, :admin]
  end
  p explicit_attribute: attempt { explicit.roles[:admin] }

  labels = Class.new(Array).new([:member, :admin])
  def labels.map(&block) = super(&block)
  label = Class.new(String).new("admin")
  def label.to_s = "admin"
  custom = Class.new(Hash).new.merge(member: 0, admin: 9)
  custom.extend(Module.new { def each_pair(&block) = super(&block) })
  duck = Object.new
  def duck.respond_to_missing?(name, *) = name == :to_hash
  def duck.method_missing(name, *) = name == :to_hash ? raise("unexpected conversion") : super
  key = +"admin"
  def key.to_s = raise("unexpected conversion")
  key.singleton_class.send(:private, :to_s)
  [true, false].each do |on|
    ActiveRecord.enum_array_uses_column_type = on
    [[:low, :high], { low: 0, high: 1 }].each do |definition|
      k = Class.new(ActiveRecord::Base) do
        self.table_name = "users"
        enum :level, definition
      end
      h = k.levels.to_hash
      p enabled: on, declaration: definition.class, snapshot: h.class, frozen: h.frozen?,
        high: h[:high], positional: k.where("level = ?", h[:high]).count, named: k.where("level = :high", h).count
      [k.levels.dup, k.levels.with_indifferent_access].each do |copy|
        raise unless copy[:high] == 1 && !copy.frozen? && k.where("level = :high", copy).sole.id == user.id
      end
    end

    [labels.freeze, ["member", label.freeze].freeze, custom.freeze, duck, [:member, "admin"]].each do |definition|
      puts "diff #{on} #{attempt {
        klass = Class.new(ActiveRecord::Base) do
          self.table_name = "users"
          enum :role, definition, scopes: false
        end
        m = klass.roles
        fiber = Fiber.new { m.map { |k, v| Fiber.yield [k, v] } }
        m.keys.clear
        [m.keys, m[key], m[:admin], m.fetch(:missing, false), m.fetch(:missing) { 7 },
          m.to_a, m.to_json, JSON.generate(m), m.frozen?, attempt { m.clear },
          fiber.resume, fiber.resume, klass.defined_enums["role"] == m]
      }.inspect}"
    end
  end
end
