# prints SQL-independent results of many query forms; compare between Rails versions and heads
$VERBOSE = nil
require File.join(Dir.pwd, 'spec/database_helper'); require File.join(Dir.pwd, 'spec/models')
store = Store.create!(name: 's'); coll = PenCollection.create!
pens = [['a',1,'red'],['b',2,'blue'],['c',3,'red'],['d',4,'green']].map { |n,p,c| Pen.create!(name: n, price: p, color: c, store: store, pen_collection: coll) }
pens.each { |p| 2.times { |i| p.pen_caps.create!(size: "s#{i}"); p.product.buyers.create!(name: "b#{i}") } }
Product.create!(name: 'plain', price: 9)
lid = Inventory::PenLid.create!(name: 'lid', price: 5, color: 'red')
def n(r) = r.respond_to?(:map) ? r.map { |x| x.respond_to?(:name) ? x.name : x } : (r.respond_to?(:name) ? r.name : r)
class Pen; has_many :buyers2, through: :product, source: :buyers; has_one :store2, through: :product, source: :store; end
class PenCap; has_one :coll2, through: :pen, source: :pen_collection; has_one :prod2, through: :pen, source: :product; end
class PenCollection; has_many :caps, through: :pens, source: :pen_caps; end
class Store; has_many :buyers, through: :products; end
T = {
  cap_pen: -> { PenCap.all.map { |c| c.pen.name } }, cap_preload: -> { PenCap.preload(pen: :product).map { |c| c.pen.name } }, cap_inc: -> { PenCap.includes(:pen).where(size: 's0').map { |c| c.pen.name } },
  coll_pens: -> { coll.pens }, coll_preload: -> { PenCollection.preload(:pens, :caps).map { |c| [c.pens.map(&:name), c.caps.size] } }, coll_caps: -> { coll.caps.map(&:size) }, coll_eager: -> { PenCollection.eager_load(:pens).order('pens.id').map { |c| c.pens.map(&:name) } },
  through: -> { pens[0].buyers2 }, through_pre: -> { Pen.preload(:buyers2, :store2).map { |x| [x.buyers2.size, x.store2.name] } }, through_one: -> { PenCap.preload(:prod2, :coll2).map { |c| [c.prod2.name, c.coll2.id] } }, store_buyers: -> { store.buyers.size },
  specific: -> { Product.order(:id).map { |x| x.specific.class.name } }, specific_pre: -> { Product.preload(:actable).order(:id).map { |x| x.actable.class.name } }, coll_exists: -> { coll.pens.exists?(name: 'a') }, coll_find_by: -> { coll.pens.find_by(name: 'b') }, coll_build: -> { coll.pens.where(name: 'x').build.name }, coll_limit: -> { coll.pens.eager_load(:pen_caps).limit(1) },
  frozen: -> { Pen.where({name: 'a'}.freeze) }, frozen_exists: -> { Pen.exists?({name: 'a'}.freeze) }, frozen_find_by: -> { Pen.find_by({name: 'a'}.freeze) }, composite_mixed: -> { Pen.where([:id, :color] => [[pens[0].id, 'red']], name: 'a') }, composite_bang: -> { Pen.all.where!([:id, :color] => [[pens[0].id, 'red']]) },
  both_tables: -> { Pen.where(products: {price: 1}, name: 'a') }, both_tables_s: -> { Pen.where('products' => {price: 2}, name: 'a') }, find_or_create: -> { Pen.find_or_create_by!(name: 'a', color: 'red').name }, uniq: -> { c = Class.new(ActiveRecord::Base) { self.table_name = 'pens'; def self.name = 'Pen9'; validates_uniqueness_of :color }; c.new(color: 'red').valid? }, sti_range: -> { Pen.where(price: 2..3) }, subq: -> { Pen.where(id: Pen.where(name: 'a').select(:id)) }, limit_lock: -> { pens[1].lock!.name }, pluck_limit: -> { Pen.eager_load(:pen_caps).order(:id).limit(1).pluck(:size) }, sum: -> { Pen.where(color: 'red').sum(:price) }, update_eager: -> { Pen.joins(:pen_caps).where(color: 'red').limit(1).update_all(color: 'red') }, excluding: -> { Pen.excluding(pens[0]) }, invert: -> { Pen.where(color: 'red').invert_where },
  where_name: -> { Pen.where(name: 'a') }, where_str_key: -> { Pen.where('name' => 'a') },
  where_mixed: -> { Pen.where(name: %w[a c], color: 'red') }, where_table: -> { Pen.where(pens: {name: 'a', color: 'red'}) },
  where_products: -> { Pen.where(products: {name: 'a'}) }, where_dot: -> { Pen.where('products.name' => 'a') },
  where_bind: -> { Pen.where('products.name = ?', 'a') }, where_named: -> { Pen.where('products.name = :n', n: 'a') },
  where_array: -> { Pen.where(['products.name = ?', 'a']) }, where_bang: -> { Pen.all.where!(name: 'a') },
  where_bang_bind: -> { Pen.all.where!('products.name = ?', 'a') }, where_bang_named: -> { Pen.all.where!('products.name = :n', n: 'a') },
  where_not: -> { Pen.where.not(name: 'a') }, where_not_color: -> { Pen.where.not(color: 'red') },
  rewhere: -> { Pen.where(color: 'red').rewhere(color: 'blue') }, rewhere_name: -> { Pen.where(name: 'a').rewhere(name: 'b') },
  or_: -> { Pen.where(name: 'a').or(Pen.where(color: 'blue')) }, merge: -> { Pen.where(color: 'red').merge(Pen.where(name: 'a')) },
  merge_hash: -> { Pen.all.merge(where: {name: 'a'}) }, find: -> { Pen.find(pens[1].id) }, find_many: -> { Pen.find(pens.first(2).map(&:id)) },
  find_by: -> { Pen.find_by(name: 'b') }, find_by_color: -> { Pen.find_by(color: 'blue') }, find_by_id: -> { Pen.find_by(id: pens[2].id) },
  exists_name: -> { Pen.exists?(name: 'a') }, exists_no: -> { Pen.exists?(name: 'zz') }, exists_id: -> { Pen.exists?(pens[0].id) }, exists_scope: -> { Pen.where(color: 'red').exists?(name: 'c') }, exists_arr: -> { Pen.exists?(['color = ?', 'red']) }, exists: -> { Pen.exists? }, exists_products: -> { Product.exists?(name: 'a') },
  foi: -> { [Pen.find_or_initialize_by(name: 'a').persisted?, Pen.find_or_initialize_by(name: 'q', color: 'z').then { |x| [x.name, x.color, x.persisted?] }] },
  new_scope: -> { Pen.where(name: 'q', price: 1.5, color: 'z').new.then { |x| [x.name, x.price, x.color] } },
  eager_limit: -> { Pen.eager_load(:pen_caps).limit(2) }, eager_limit_where: -> { Pen.eager_load(:pen_caps).where(color: 'red').order(:id).limit(1) },
  eager_limit_name: -> { Pen.eager_load(:pen_caps).where(name: %w[b c]).order(:id).limit(1) }, eager_first: -> { Pen.eager_load(:pen_caps).first }, eager_count: -> { Pen.eager_load(:pen_caps).limit(2).count }, eager_offset: -> { Pen.eager_load(:pen_caps).order(:id).offset(1).limit(2) }, eager_refs: -> { Pen.includes(:pen_caps).references(:pen_caps).order(:id).limit(2) }, eager_exists: -> { Pen.eager_load(:pen_caps).limit(1).exists? }, eager_prod_limit: -> { Product.eager_load(:buyers).order(:id).limit(2) },
  eager_super: -> { Pen.joins(:product).eager_load(product: :buyers).order(:id).limit(2) },
  missing: -> { Pen.where.missing(:pen_caps) }, associated: -> { Pen.where.associated(:pen_collection).distinct }, missing_coll: -> { Pen.where.missing(:pen_collection) },
  coll: -> { Pen.where(pen_collection: coll) }, store: -> { Pen.where(store: store) }, store_id: -> { Pen.where(store_id: store.id) }, has_many: -> { coll.pens.where(name: 'a') }, joins: -> { Pen.joins(:pen_caps, :buyers).where(pen_caps: {size: 's0'}, buyers: {name: 'b0'}).distinct },
  actables: -> { Pen.where(name: 'a').actables }, in_batches: -> { Pen.where(color: 'red').in_batches(of: 1).map { |b| b.pluck(:id) } }, find_each: -> { Pen.where(name: %w[a b]).find_each(batch_size: 1).to_a }, update_all: -> { Pen.where(color: 'green').update_all(color: 'green') }, delete_none: -> { Pen.where(color: 'none').delete_all }, pluck: -> { Pen.where(name: 'a').pluck(:color) }, count: -> { Pen.where(name: 'a').count }, composite: -> { Pen.where([:id, :color] => [[pens[0].id, 'red']]) },
  lid_ns: -> { Inventory::PenLid.where(name: 'lid') }, lid_exists: -> { Inventory::PenLid.exists?(name: 'lid') }, iso: -> { IsolatedPen.where(color: 'red').size }, empty: -> { Pen.where({}).size }, nil_: -> { Pen.where(nil).size }, none_: -> { Pen.where(name: []) },
  unscoped: -> { Pen.unscoped.where(color: 'red').size }, touch: -> { pens[0].touch }, reload: -> { pens[0].reload.name }, lock: -> { pens[0].update!(name: 'a') }, find_sole: -> { Pen.where(name: 'a').sole }, refl: -> { [Pen.acting_as_reflection.class, Pen.acting_as_reflection.equal?(Pen.reflect_on_association(:product)), Product.actable_reflection.equal?(Product.reflect_on_association(:actable)), Pen.acting_as?, Pen.acting_as?(Product), Pen.acting_as?(:product), Product.actable?, Pen.is_a?(Product), Inventory::PenLid.acting_as_reflection.class_name] },
  caller_hash: -> { h = {name: 'a', pens: {color: 'red'}}; Pen.where(h).to_a; h },
  increment: -> { Pen.update_counters(pens[0].id, pen_collection_id: 0) }, destroy: -> { [pens[3].destroy, Product.exists?(name: 'd'), PenCap.count] },
}
T.each { |k, f| r = begin; v = f.call; v = v.to_a if v.is_a?(ActiveRecord::Relation); n(v).inspect; rescue Exception => e; "#{e.class}: #{e.message.lines.first.strip[0, 110]}"; end; puts "#{k}: #{r}" }
