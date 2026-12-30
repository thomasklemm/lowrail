# Four kinds of mistake: defaults shared between records, ungrouped bound literals, out-of-range values, anonymous classes. One line per case.
require "active_record"; require "action_controller"; require "action_mailer"; require "active_job"; require "active_support/all"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveJob::Base.logger = nil; ActiveJob::Base.queue_adapter = :test
ActiveRecord::Schema.define do
  create_table(:items) { |t| t.integer :n; t.string :s, default: "abc"; t.text :j, default: '{"a":{"b":[1]}}'; t.binary :b, default: "xy"; t.decimal :d, default: 1.5; t.integer :box_id; t.string :type; t.datetime :at; t.json :js, default: { "k" => ["v"] } }
  create_table(:boxes) { |t| t.integer :n; t.string :label; t.integer :items_count, default: 0 }
end
class Box < ActiveRecord::Base; has_many :items; has_many :bound, -> { where(Arel.sql("items.n = ? OR items.n = ?", 1, 3)) }, class_name: "Item"; has_many :big, -> { where(n: 2**70) }, class_name: "Item"; has_one :top, -> { order(:n) }, class_name: "Item"; end
class Item < ActiveRecord::Base; self.inheritance_column = nil; belongs_to :box, optional: true; scope :bnd, -> { where(Arel.sql("n = ? OR n = ?", 1, 3)) }; end
def kase(l) = puts("#{l}: #{begin r = yield; r.is_a?(String) ? r : r.inspect; rescue => e; "#{e.class} #{e.message.lines.first.strip.gsub(/0x\h+/, "0x")[0, 130]}"; end}")
3.times { |i| Box.create!(n: i, label: "b#{i}") }; 6.times { |i| Item.create!(n: i, box_id: i % 3 + 1, s: "s#{i}") }

# defaults
types = { "string" => [:string, "abc", ->(v) { v << "!" }], "array default" => [ActiveModel::Type::Value.new, ["a"], ->(v) { v << 1 }], "hash default" => [ActiveModel::Type::Value.new, { a: 1 }, ->(v) { v[:z] = 1 }], "proc" => [ActiveModel::Type::Value.new, -> { [] }, ->(v) { v << 1 }], "binary" => [:binary, "xy", ->(v) { v.to_s << "!" }], "immutable_string" => [:immutable_string, "abc", ->(v) { v << "!" }], "nested" => [ActiveModel::Type::Value.new, { a: [1] }, ->(v) { v[:a] << 2 }], "json" => [ActiveRecord::Type::Json.new, { "a" => [1] }, ->(v) { v["a"] << 2 }], "set" => [ActiveModel::Type::Value.new, Set[1], ->(v) { v << 2 }] }
types.each do |name, (type, default, mutate)|
  ar = Class.new(ActiveRecord::Base) { self.table_name = "items"; self.inheritance_column = nil; attribute :x, type, default: default; def self.name = "ArX" }
  am = Class.new { include ActiveModel::Model; include ActiveModel::Attributes; attribute :x, type, default: default; def self.name = "AmX" }
  { "record" => ar, "model" => am }.each { |k, c| kase("default #{name} #{k}") { a = c.new; mutate.(a.x); [a.x, c.new.x, (a.x_changed? if k == "record"), (c.column_defaults["x"] if k == "record")] } }
end
class Ser < ActiveRecord::Base; self.table_name = "items"; self.inheritance_column = nil; serialize :j, coder: JSON; end
class Sto < ActiveRecord::Base; self.table_name = "items"; self.inheritance_column = nil; store :j, accessors: [:a], coder: JSON; end
class Nrm < ActiveRecord::Base; self.table_name = "items"; self.inheritance_column = nil; normalizes :s, with: ->(v) { v }; end
{ "column string" => [Item, :s, ->(v) { v << "!" }], "column json" => [Item, :js, ->(v) { v["k"] << 1 }], "column binary" => [Item, :b, ->(v) { v.to_s << "!" }], "serialize" => [Ser, :j, ->(v) { v["a"]["b"] << 2 }], "store" => [Sto, :j, ->(v) { v["a"]["b"] << 2 }], "normalizes" => [Nrm, :s, ->(v) { v << "!" }] }.each do |l, (c, a, m)|
  kase("default #{l}") { r = c.new; m.(r[a]); [r[a], c.new[a], r.changed?, c.column_defaults[a.to_s]] }
  kase("default #{l} dup/clone") { r = c.create!; d = r.dup; m.(d[a]); [r.reload[a], d[a], c.new[a]] }
  kase("default #{l} unscoped new") { r = c.where(n: 1).new; m.(r[a]); [c.where(n: 1).new[a]] }
end

# bound literals
B = -> { Arel.sql("n = ? OR n = ?", 1, 3) }; BN = -> { Arel.sql("n = :a OR n = :b", a: 1, b: 3) }
q = {
  "where.where" => -> { Item.where(B[]).where(n: [2, 3]) }, "named" => -> { Item.where(BN[]).where(n: 3) }, "not" => -> { Item.where.not(B[]).where(n: 2) }, "or" => -> { Item.where(n: 2).or(Item.where(B[])).where(box_id: 1) },
  "and" => -> { Item.where(n: 1).and(Item.where(B[])) }, "merge" => -> { Item.where(n: 2).merge(Item.where(B[])) }, "rewhere" => -> { Item.where(n: 2).rewhere(n: 3).where(B[]) }, "invert" => -> { Item.where(B[]).where(n: 2).invert_where },
  "having" => -> { Item.group(:n).having(B[]).having(n: 3).select(:n) }, "scope" => -> { Item.bnd.where(n: 2) }, "assoc" => -> { Box.joins(:bound).where(id: 1) }, "assoc eager" => -> { Box.eager_load(:bound).where(id: 1) }, "assoc left" => -> { Box.left_joins(:bound).where(id: 1) },
  "missing" => -> { Box.where.missing(:bound) }, "associated" => -> { Box.where.associated(:bound) }, "excluding" => -> { Item.where(B[]).excluding(Item.first) }, "from" => -> { Item.from(Item.where(B[]), :items).where(n: 1) }, "in subquery" => -> { Item.where(id: Item.where(B[])).where(n: 1) },
  "arel and" => -> { Item.where(Item.arel_table[:n].eq(1).and(B[])) }, "arel or" => -> { Item.where(Item.arel_table[:n].eq(2).or(B[])).where(box_id: 1) }, "literal and" => -> { Item.where(B[].and(Item.arel_table[:n].eq(1))) }, "literal not" => -> { Item.where(B[].not).where(n: 2) },
  "joins on" => -> { Box.joins(Box.arel_table.join(Item.arel_table).on(Item.arel_table[:box_id].eq(Box.arel_table[:id]), Arel.sql("items.n = ? OR items.n = ?", 1, 3)).join_sources) }, "case" => -> { Item.where(Arel::Nodes::Case.new.when(B[]).then(1).else(0).eq(1)) },
  "order" => -> { Item.order(Arel.sql("n = ?", 1), :id).where(n: 1) }, "in_order_of" => -> { Item.in_order_of(:n, [3, 1]) }, "select" => -> { Item.select(Arel.sql("n + ? AS m", 1)).where(n: 1) }, "group" => -> { Item.group(Arel.sql("n + ?", 1)).select("count(*)") }, "with" => -> { Item.with(x: Item.where(B[])).from("x AS items").where(n: 1) },
  "optimizer" => -> { Item.where(B[]).annotate("x") }, "pluck" => -> { Item.where(n: 1).where(B[]).reorder(nil) }, "union" => -> { Item.where("n = ? OR n = ?", 1, 3).where(n: 2) }, "string named" => -> { Item.where("n = :a OR n = :b", a: 1, b: 3).where(n: 2) }, "blank" => -> { Item.where("", {}).where(n: 1) }, "array" => -> { Item.where(["n = ? OR n = ?", 1, 3]).where(n: 2) }, "array not" => -> { Item.where.not(["n = ? OR n = ?", 1, 3]).where(n: 2) },
}
q.each { |l, r| kase("sql #{l}") { x = r.call; "#{x.to_sql} => #{x.to_a.size}" }; kase("sql #{l} count/exists") { x = r.call; [x.count, x.exists?] }; kase("sql #{l} update/delete") { ActiveRecord::Base.transaction { v = [r.call.update_all(n: 9), r.call.delete_all]; $v = v; raise ActiveRecord::Rollback }; $v } }

# out of range and odd values
H = 2**70
vals = { "big" => H, "neg big" => -H, "list" => [1, H], "only big list" => [H], "range" => (1..H), "range big" => (H..H + 1), "endless" => (H..), "nan" => Float::NAN, "string" => "x", "bigdecimal" => BigDecimal("1e40"), "nil list" => [nil, H], "empty" => [], "inf" => (1..Float::INFINITY), "float" => 1.5 }
vals.each do |l, v|
  { "where" => -> { Item.where(n: v).count }, "not" => -> { Item.where.not(n: v).count }, "or" => -> { Item.where(n: v).or(Item.where(n: 1)).count }, "or same" => -> { Item.where(n: v).or(Item.where(n: v)).count }, "merge" => -> { Item.where(n: 1).merge(Item.where(n: v)).count }, "chain" => -> { Item.where(n: v).where(n: v).count }, "rewhere" => -> { Item.where(n: v).rewhere(n: 1).count }, "unscope" => -> { Item.where(n: v).unscope(where: :n).count }, "and" => -> { Item.where(n: v).and(Item.where(n: v, s: "s1")).count }, "exists?" => -> { Item.exists?(n: v) }, "find_by" => -> { Item.find_by(n: v)&.id }, "find" => -> { Item.find(v.is_a?(Range) ? 1 : v).class }, "find_or_initialize" => -> { Item.where(id: v).first_or_initialize.new_record? }, "delete_by" => -> { Item.where(n: 99).delete_by(n: v) }, "join" => -> { Box.joins(:items).where(items: { n: v }).count }, "ids_in" => -> { Item.where(id: Item.where(n: v)).count }, "having" => -> { Item.group(:n).having(n: v).count.size }, "eager" => -> { Box.eager_load(:items).where(items: { n: v }).to_a.size }, "excluding hash" => -> { Item.where(n: v).excluding(Item.first).count }, "structurally ==" => -> { Item.where(n: v) == Item.where(n: v) }, "hash" => -> { Item.where(n: v).where_clause.hash.class }, "calc" => -> { Item.where(n: v).sum(:n) }, "17" => -> { Item.where(id: (1..20).to_a, n: v).or(Item.where(id: (1..20).to_a)).count }, "invert" => -> { Item.where(n: v).invert_where.count } }.each { |o, f| kase("range #{l} #{o}") { f.call } }
end
kase("range assoc join") { Box.joins(:big).count }; kase("range assoc eager") { Box.eager_load(:big).to_a.size }; kase("range assoc preload") { Box.preload(:big).flat_map { |b| b.big.to_a } }; kase("range assoc lazy") { Box.first.big.to_a }; kase("range assoc build") { Box.first.big.build.n }

# anonymous classes
kase("anon controller") { c = Class.new(ActionController::Base) { def index = head(:ok) }; [c.controller_path, c.controller_name, c.action_methods.to_a, c.action(:index).call(Rack::MockRequest.env_for("/"))[0]] }
kase("anon api controller") { c = Class.new(ActionController::API) { def index = render(json: {}) }; c.action(:index).call(Rack::MockRequest.env_for("/"))[0] }
kase("anon controller helpers") { c = Class.new(ActionController::Base) { helper_method :x; def x = 1; layout false; rescue_from(StandardError) { head 418 }; before_action { raise "x" }; def index; end }; c.action(:index).call(Rack::MockRequest.env_for("/"))[0] }
kase("anon controller params wrapper") { c = Class.new(ActionController::Base) { wrap_parameters format: [:json]; skip_forgery_protection; def create = render(json: params.to_unsafe_h) }; r = c.action(:create).call(Rack::MockRequest.env_for("/", method: "POST", input: '{"a":1}', "CONTENT_TYPE" => "application/json")); [r[0], r[2].each.to_a.join] }
kase("anon controller layout") { Class.new(ActionController::Base) { layout "x" }.new.class._layout }
kase("anon mailer") { c = Class.new(ActionMailer::Base) { def hi = mail(to: "a@b", from: "c@d", subject: "s", body: "b") }; c.hi.message.subject }
kase("anon mailer default i18n") { c = Class.new(ActionMailer::Base) { def hi = mail(to: "a@b", from: "c@d", body: "b") }; c.hi.message.subject }
kase("anon job") { c = Class.new(ActiveJob::Base) { def perform(*) = 1 }; c.perform_now }
kase("anon job later") { c = Class.new(ActiveJob::Base) { retry_on StandardError; def perform(*) = 1 }; c.perform_later(1).class.name }
kase("anon model") { c = Class.new(ActiveRecord::Base) { self.table_name = "items"; self.inheritance_column = nil }; [c.new.inspect.size > 3, c.first.class.name, c.count, c.where(n: 1).to_sql] }
kase("anon model name") { Class.new(ActiveRecord::Base) { self.table_name = "items" }.model_name }
kase("anon model validation") { c = Class.new(ActiveRecord::Base) { self.table_name = "items"; self.inheritance_column = nil; validates :s, presence: true }; r = c.new(s: ""); r.valid?; r.errors.full_messages }
kase("anon model assoc") { c = Class.new(ActiveRecord::Base) { self.table_name = "boxes"; has_many :items, foreign_key: :box_id }; c.first.items.size }
kase("anon model assoc default fk") { c = Class.new(ActiveRecord::Base) { self.table_name = "boxes"; has_many :items }; c.first.items.size }
kase("anon model callbacks") { c = Class.new(ActiveRecord::Base) { self.table_name = "items"; self.inheritance_column = nil; after_commit { @x = 1 }; enum :n, { a: 1 }; normalizes :s, with: ->(x) { x.strip } }; c.create!(s: " a ").s }
kase("anon model subclass") { c = Class.new(Item) { validates :s, presence: true }; [c.table_name, c.create!(s: "q").s, c.model_name.name] }
kase("anon model marshal") { Marshal.dump(Class.new(Item).new).size.positive? }
kase("anon model cache_key") { Class.new(Item).first.cache_key }
kase("anon model serial") { Class.new(Item).first.as_json(only: :n) }
kase("anon active model") { c = Class.new { include ActiveModel::Model; attr_accessor :a; validates :a, presence: true }; c.new.valid? }
kase("anon active model named") { c = Class.new { include ActiveModel::Model; attr_accessor :a; validates :a, presence: true; def self.name = "Foo" }; r = c.new; r.valid?; r.errors.full_messages }
kase("anon current attributes") { c = Class.new(ActiveSupport::CurrentAttributes) { attribute :u, default: 1; resets { } }; c.u = 2; [c.u, c.set(u: 3) { c.u }, c.reset && c.u] }
[ActiveSupport::Cache::MemoryStore, ActiveSupport::Cache::NullStore].each { |k| kase("anon #{k}") { c = Class.new(k).new; c.fetch("a") { 1 }; [c.read("a"), c.read_multi("a"), c.fetch_multi("b") { 2 }, c.inspect.size.positive?] } }
kase("anon file store") { require "tmpdir"; c = Class.new(ActiveSupport::Cache::FileStore).new(Dir.mktmpdir); c.write("a", 1); c.with_local_cache { c.read("a") } }
kase("anon view") { ActionView::Base.with_empty_template_cache.with_view_paths([]).render(inline: "<%= 1 %>") }
kase("anon helper module") { Class.new(ActionController::Base) { helper { def zz = 1 } }.helpers.zz }
kase("anon log subscriber") { c = Class.new(ActiveSupport::LogSubscriber) { def x(e) = 1 }; c.attach_to(:zzz); ActiveSupport::Notifications.instrument("x.zzz"); :ok }
kase("anon subscriber") { c = Class.new(ActiveSupport::Subscriber) { def x(e) = 1 }; c.attach_to(:zzy); ActiveSupport::Notifications.instrument("x.zzy"); :ok }
kase("anon callbacks") { c = Class.new { include ActiveSupport::Callbacks; define_callbacks :s; set_callback(:s, :before) { @a = 1 }; def r = run_callbacks(:s) { @a } }; Class.new(c) { set_callback(:s, :after) { } }.new.r }
kase("anon rescuable") { c = Class.new { include ActiveSupport::Rescuable; rescue_from("StandardError") { |e| e.message } }; c.new.rescue_with_handler(RuntimeError.new("x"))&.message }
kase("anon error") { raise Class.new(ActiveRecord::RecordInvalid) }
kase("anon migration") { ActiveRecord::Migration.verbose = false; Class.new(ActiveRecord::Migration[8.0]) { def change = create_table(:zed) { |t| t.integer :a } }.migrate(:up); ActiveRecord::Base.connection.table_exists?(:zed) }
kase("anon serializer") { c = Class.new(ActiveJob::Serializers::ObjectSerializer) { def klass = Range; def serialize(r) = super("a" => 1) }; c.instance.class.name }
