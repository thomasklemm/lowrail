require_relative "db"; AR.establish_connection(CONF); K = AR.connection
K.create_table(:tg_kids, force: true) { |t| t.integer :rec_id }
K.create_table(:tg_recs, force: true) { |t| t.string :name; t.integer :qty, default: 2; t.integer :kids_count, default: 0; t.datetime :at; t.datetime :updated_at; t.virtual :dbl, type: :integer, as: "qty * 2", stored: true; t.virtual :pop, type: :boolean, as: "kids_count > 0", stored: true }
class Rec < AR; self.table_name = "tg_recs"; has_many :kids, class_name: "Kid"; end
class Kid < AR; self.table_name = "tg_kids"; belongs_to :rec, counter_cache: :kids_count, touch: true; end
T = ->(l, &b) { r = Rec.create!(name: "a"); v = begin b.(r).inspect; rescue => e; "#{e.class}: #{e.message.lines.first.strip[0, 90]}"; end; sq = 0; s = ActiveSupport::Notifications.subscribe("sql.active_record") { |*a| sq += 1 if a.last[:sql] =~ /\AUPDATE/ }; ch = r.changes; lk = begin r.lock!; "ok"; rescue => e; "#{e.class}: #{e.message.strip[0, 60]}"; end; sv = r.save; ActiveSupport::Notifications.unsubscribe(s); puts "#{l}: #{v} changes=#{ch} lock!=#{lk} save updates=#{sq}" }
T.("update_columns, touch") { |r| r.update_columns(qty: 5); r.touch }
T.("other writer, touch") { |r| Rec.where(id: r.id).update_all(qty: 6); r.touch }
T.("dirty, touch") { |r| r.qty = 9; r.touch; r.dbl }
T.("kid create, touch") { |r| r.kids.create!; r.touch }
T.("Kid.create(rec:)") { |r| Kid.create!(rec: r); r.pop }
T.("two kids") { |r| 2.times { Kid.create!(rec: r) }; r.pop }
T.("increment! touch, touch") { |r| r.increment!(:qty, touch: true); r.touch }
T.("update") { |r| r.update!(qty: 8); [r.dbl, r.saved_changes.keys] }
T.("update_attribute") { |r| r.update_attribute(:qty, 8); r.dbl }
