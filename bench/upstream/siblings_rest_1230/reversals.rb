# Migrations written with `change`, run up and down on SQLite, and what the recorder makes of each command. Also Relation#merge.
gem "sqlite3"
require "active_record"
require "logger"
ActiveRecord::Migration.verbose = false
def show(name)
  value = begin
    yield
  rescue Exception => e
    "#{e.class}: #{e.message.lines.map(&:strip).reject(&:empty?).first(2).join(" ")[0, 170]}"
  end
  puts "#{name} => #{value}"
end
def flat(cmds)
  cmds.map do |c|
    c = c.dup
    blk = c.last.is_a?(Proc) || c.last.nil? ? c.pop : nil
    name, args, kw = c
    a = args.dup
    kw = a.pop if (kw.nil? || kw.empty?) && a.last.is_a?(Hash)
    [name, a, (kw || {}).sort_by { |k, _| k.to_s }.to_h, !blk.nil?]
  end.inspect
end
CMDS = {
  create_table: -> { create_table(:x, id: :uuid, if_not_exists: true) { |t| t.string :a } }, create_table_none: -> { create_table :x }, create_table_hash: -> { create_table(:x, { id: false }) },
  drop_table: -> { drop_table(:x) { |t| t.string :a } }, drop_table_opts: -> { drop_table :x, id: false }, drop_table_if: -> { drop_table :x, if_exists: true }, drop_table_if_block: -> { drop_table(:x, if_exists: true) { |t| } }, drop_two: -> { drop_table(:x, :y) { } }, drop_none: -> { drop_table :x },
  join: -> { create_join_table :a, :b }, join_opts: -> { create_join_table(:a, :b, table_name: :ab, column_options: { null: true }) { |t| t.index :a_id } }, drop_join: -> { drop_join_table :a, :b }, drop_join_t: -> { drop_join_table(:a, :b, table_name: "q") { } },
  rename_table: -> { rename_table :a, :b }, add_column: -> { add_column :t, :c, :string, null: false, default: "x" }, add_column_if: -> { add_column :t, :c, :string, if_not_exists: true }, add_columns: -> { add_columns :t, :c, :d, type: :string, null: false },
  remove_column: -> { remove_column :t, :c, :string, null: false }, remove_column_none: -> { remove_column :t, :c }, remove_column_opts: -> { remove_column :t, :c, null: false }, remove_column_if: -> { remove_column :t, :c, :string, if_exists: true }, remove_columns: -> { remove_columns :t, :c, :d, type: :string, null: true }, remove_columns_none: -> { remove_columns :t, :c, :d },
  rename_column: -> { rename_column :t, :a, :b }, add_index: -> { add_index :t, [:a, :b], unique: true, name: "i" }, add_index_if: -> { add_index :t, :a, if_not_exists: true }, add_index_none: -> { add_index :t, :a }, remove_index: -> { remove_index :t, :a, name: "i" }, remove_index_col: -> { remove_index :t, column: [:a, :b], unique: true }, remove_index_name: -> { remove_index :t, name: "i" }, remove_index_none: -> { remove_index :t }, remove_index_if: -> { remove_index :t, :a, if_exists: true }, rename_index: -> { rename_index :t, "a", "b" },
  add_reference: -> { add_reference :t, :u, foreign_key: true, index: { unique: true }, polymorphic: false }, add_belongs_to: -> { add_belongs_to :t, :u }, remove_reference: -> { remove_reference :t, :u, foreign_key: true }, remove_belongs_to: -> { remove_belongs_to :t, :u }, add_reference_if: -> { add_reference :t, :u, if_not_exists: true },
  timestamps: -> { add_timestamps :t, null: true, precision: 3 }, remove_timestamps: -> { remove_timestamps :t }, default: -> { change_column_default :t, :c, from: 1, to: 2 }, default_hash: -> { change_column_default :t, :c, { from: 1, to: 2 } }, default_plain: -> { change_column_default :t, :c, 2 }, default_nil: -> { change_column_default :t, :c, from: nil, to: false }, default_strkeys: -> { change_column_default :t, :c, { "from" => 1, "to" => 2 } }, default_only_to: -> { change_column_default :t, :c, to: 2 },
  null: -> { change_column_null :t, :c, false }, null_default: -> { change_column_null :t, :c, true, 5 }, comment: -> { change_column_comment :t, :c, from: "a", to: "b" }, comment_hash: -> { change_column_comment :t, :c, { from: "a", to: "b" } }, comment_plain: -> { change_column_comment :t, :c, "b" }, tcomment: -> { change_table_comment :t, from: "a", to: "b" }, tcomment_hash: -> { change_table_comment :t, { from: "a", to: "b" } }, tcomment_plain: -> { change_table_comment :t, "b" },
  fk: -> { add_foreign_key :a, :bs, column: :b_id, on_delete: :cascade }, fk_none: -> { add_foreign_key :a, :bs }, fk_if: -> { add_foreign_key :a, :bs, if_not_exists: true }, rfk: -> { remove_foreign_key :a, :bs, column: :b_id }, rfk_none: -> { remove_foreign_key :a }, rfk_col: -> { remove_foreign_key :a, column: :b_id }, rfk_to: -> { remove_foreign_key :a, to_table: :bs, column: :b_id }, rfk_if: -> { remove_foreign_key :a, :bs, if_exists: true },
  check: -> { add_check_constraint :t, "a > 1", name: "n", validate: false }, check_none: -> { add_check_constraint :t, "a > 1" }, check_if: -> { add_check_constraint :t, "a > 1", name: "n", if_not_exists: true }, rcheck: -> { remove_check_constraint :t, "a > 1", name: "n" }, rcheck_name: -> { remove_check_constraint :t, name: "n" }, rcheck_if: -> { remove_check_constraint :t, "a > 1", name: "n", if_exists: true },
  excl: -> { add_exclusion_constraint :t, "r WITH &&", using: :gist, name: "e" }, rexcl: -> { remove_exclusion_constraint :t, "r WITH &&", name: "e" }, rexcl_name: -> { remove_exclusion_constraint :t, name: "e" }, uniq: -> { add_unique_constraint :t, [:a], deferrable: :immediate, name: "u" }, uniq_index: -> { add_unique_constraint :t, using_index: "i" }, runiq: -> { remove_unique_constraint :t, [:a], name: "u" }, runiq_name: -> { remove_unique_constraint :t, name: "u" }, runiq_index: -> { remove_unique_constraint :t, using_index: "i", name: "u" },
  ext: -> { enable_extension "x" }, dext: -> { disable_extension "x" }, enum: -> { create_enum :e, %w[a b] }, denum: -> { drop_enum :e, %w[a b] }, denum_none: -> { drop_enum :e }, denum_if: -> { drop_enum :e, %w[a], if_exists: true }, renum: -> { rename_enum :a, :b }, renum_to: -> { rename_enum :a, to: :b }, renumv: -> { rename_enum_value :e, from: "a", to: "b" }, renumv_hash: -> { rename_enum_value :e, { from: "a", to: "b" } }, renumv_only: -> { rename_enum_value :e, from: "a" }, addenumv: -> { add_enum_value :e, "x", after: "a" },
  schema: -> { create_schema "s" }, dschema: -> { drop_schema "s", if_exists: true }, virt: -> { create_virtual_table :v, :fts5, ["a"] }, dvirt: -> { drop_virtual_table :v, :fts5, ["a"] }, dvirt_none: -> { drop_virtual_table :v }, enidx: -> { enable_index :t, :i }, disidx: -> { disable_index :t, :i }, change_column: -> { change_column :t, :c, :text }, execute: -> { execute "x" }, transaction: -> { transaction { add_column :t, :c, :string; add_index :t, :c } }, execute_block: -> { execute_block { add_column :t, :c, :string } }, unknown: -> { frob :t, a: 1 },
  change_table: -> { change_table(:t) { |t| t.string :z, null: false; t.remove :q, type: :string; t.rename :a, :b; t.index :z; t.references :u; t.timestamps; t.change_null :a, false; t.change_default :a, from: 1, to: 2; t.remove_index :a; t.foreign_key :us; t.remove_foreign_key :us; t.remove_references :w; t.remove_timestamps; t.check_constraint "a", name: "b"; t.remove_check_constraint "a", name: "b"; t.rename_index "a", "b"; t.column :k, :integer, default: 4 } },
  change_table_change: -> { change_table(:t) { |t| t.change :a, :text } }, change_table_remove_none: -> { change_table(:t) { |t| t.remove :a } }
}
$n = 0
conn = -> { ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:", probe: $n += 1); ActiveRecord::Base.lease_connection }
c = conn.call
CMDS.each do |n, b|
  [false, true].each do |rev|
    show("#{n} #{rev ? "reverted" : "recorded"}") do
      r = ActiveRecord::Migration::CommandRecorder.new(c)
      rev ? r.revert { r.instance_exec(&b) } : r.instance_exec(&b)
      flat(r.commands)
    end
  end
  show("#{n} twice") { r = ActiveRecord::Migration::CommandRecorder.new(c); r.revert { r.revert { r.instance_exec(&b) } }; flat(r.commands) }
end
def dump(c) = c.tables.sort.map { |t| [t, c.columns(t).map { |x| [x.name, x.sql_type, x.null, x.default] }, c.indexes(t).map { |i| [i.name, i.columns, i.unique] }.sort, c.foreign_keys(t).map { |f| [f.to_table, f.column, f.on_delete] }.sort, c.check_constraints(t).map { |k| [k.name, k.expression] }.sort] }.inspect
SETUP = -> { create_table(:t) { |t| t.string :a, default: "1"; t.integer :c, null: true; t.string :q; t.references :w; t.index :a, name: "old" }; create_table(:us) { |t| t.string :n }; create_table(:bs); create_table(:a) { |t| t.integer :b_id } }
LIVE = {
  add_column: -> { add_column :t, :z, :string, null: false, default: "x" }, remove_column: -> { remove_column :t, :q, :string }, remove_columns: -> { remove_columns :t, :q, :c, type: :string }, index: -> { add_index :t, [:a, :c], unique: true }, rindex: -> { remove_index :t, column: :a, name: "old" }, rindex2: -> { remove_index :t, :a, name: "old" }, ref: -> { add_reference :t, :u, foreign_key: { to_table: :us } }, rref: -> { remove_reference :t, :w }, rref_fk: -> { remove_reference :t, :w, index: true, foreign_key: false },
  fk: -> { add_foreign_key :a, :bs, on_delete: :cascade }, check: -> { add_check_constraint :t, "c > 1", name: "n" }, default: -> { change_column_default :t, :a, from: "1", to: "2" }, default_hash: -> { change_column_default :t, :a, { from: "1", to: "2" } }, default_change_table: -> { change_table(:t) { |t| t.change_default :a, from: "1", to: "2" } }, null: -> { change_column_null :t, :c, false, 3 }, rename: -> { rename_column :t, :a, :aa }, rename_t: -> { rename_table :t, :tt }, rename_i: -> { rename_index :t, "old", "new" }, ts: -> { add_timestamps :t, null: true }, join: -> { create_join_table(:us, :bs) { |t| t.index :u_id } }, djoin: -> { create_join_table :us, :bs, table_name: :ub }, table: -> { create_table(:n, id: :string, if_not_exists: true) { |t| t.string :a, index: { unique: true }; t.references :us, foreign_key: true } }, drop: -> { drop_table(:bs) { |t| } },
  bulk: -> { change_table(:t, bulk: true) { |t| t.string :z; t.index :z; t.rename :a, :b; t.remove :q, type: :string } }, ct: -> { change_table(:t) { |t| t.string :z, :y; t.index [:z, :y], name: "zy"; t.references :u; t.timestamps null: true; t.check_constraint "c > 0", name: "cc" } }, rev: -> { reversible { |d| d.up { add_column :t, :up, :string }; d.down { add_column :t, :down, :string } } }, upo: -> { up_only { add_column :t, :o, :string } }, revert: -> { revert { create_table(:rr) { |t| t.string :a } } }, trans: -> { transaction { add_column :t, :tz, :string; add_index :t, :tz } }, virt: -> { create_virtual_table :v, :fts5, ["a"] }, twocol: -> { add_columns :t, :g, :h, type: :integer, default: 1 }
}
[4.2, 5.0, 5.1, 5.2, 6.0, 6.1, 7.0, 7.1, 8.0, 8.1].each do |ver|
  LIVE.each do |n, b|
    show("live #{ver} #{n}") do
      c = conn.call
      base = Class.new(ActiveRecord::Migration[ver]) { define_method(:change) { instance_exec(&SETUP) } }
      base.new.exec_migration(c, :up)
      before = dump(c)
      k = Class.new(ActiveRecord::Migration[ver]) { define_method(:change) { instance_exec(&b) } }
      k.new.exec_migration(c, :up)
      up = dump(c)
      down = begin; k.new.exec_migration(c, :down); d = dump(c); d == before ? "restored" : d; rescue StandardError => e; "#{e.class} #{e.message.lines.first.chomp[0, 120]}"; end
      "#{up} DOWN #{down}"
    end
  end
end
conn.call
ActiveRecord::Schema.define { create_table(:posts) { |t| t.string :title; t.integer :author_id; t.integer :n }; create_table(:authors) { |t| t.string :name } }
class Author < ActiveRecord::Base; has_many :posts; scope :bob, -> { where(name: "bob") }; end
class Post < ActiveRecord::Base; belongs_to :author; scope :one, -> { where(n: 1) }; scope :by, ->(x) { where(title: x) }; end
RELS = { where: -> { Post.where(n: 1) }, where2: -> { Post.where(n: [2, 3], title: "a") }, not: -> { Post.where.not(n: 1) }, or: -> { Post.where(n: 1).or(Post.where(title: "x")) }, order: -> { Post.order(:n) }, reorder: -> { Post.reorder(:title) }, limit: -> { Post.limit(3).offset(1) }, joins: -> { Post.joins(:author) }, left: -> { Post.left_joins(:author) }, author: -> { Author.bob }, author_order: -> { Author.order(:name) }, includes: -> { Post.includes(:author).references(:author) }, group: -> { Post.group(:n).having("count(*) > 1").select(:n) }, none: -> { Post.none }, distinct: -> { Post.distinct }, unscope: -> { Post.unscope(:where) }, from: -> { Post.from("posts p") }, cte: -> { Post.with(q: Post.where(n: 9)) }, rec: -> { Post.with_recursive(q: [Post.where(n: 9), Post.where(n: 8)]) }, lock: -> { Post.lock }, readonly: -> { Post.readonly }, create_with: -> { Post.create_with(n: 5) }, annotate: -> { Post.annotate("x") }, hash: -> { { where: { n: 1 } } }, proc: -> { -> { where(n: 7) } }, array: -> { [Post.new] }, nil: -> { nil }, false: -> { false }, str: -> { "x" }, extending: -> { Post.extending(Module.new) }, reverse: -> { Post.order(:n).reverse_order }, optimizer: -> { Post.optimizer_hints("h") }, scope_arg: -> { Post.by("z") } }
RELS.each { |a, x| next unless x.call.is_a?(ActiveRecord::Relation); RELS.each { |b, y| show("merge #{a} #{b}") { r = x.call.merge(y.call); r.is_a?(Array) ? r.inspect : [r.to_sql, r.readonly_value, r.create_with_value].inspect } } }
RELS.each { |a, x| next unless x.call.is_a?(ActiveRecord::Relation); %i[where order limit with with_recursive joins group].each { |k| show("except #{a} #{k}") { x.call.except(k).to_sql }; show("only #{a} #{k}") { x.call.only(k).to_sql } } }
