require "spec_helper"; require "active_record"; require "rspec/active_model/mocks"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define { create_table(:cars){|t| t.integer :owner_id; t.string :owner_type; t.integer :maker_id; t.integer :shop_code } }
class Car < ActiveRecord::Base; belongs_to :maker, optional: true; belongs_to :owner, polymorphic: true, optional: true; belongs_to :shop, primary_key: :code, foreign_key: :shop_code, optional: true; end
RSpec.describe "mocks by name" do
  def t; r = yield; r.inspect; rescue Exception => e; "#{e.class}: #{e.message[0,110]}"; end
  it "x" do
    m = mock_model("Maker"); o = mock_model("Owner"); s = mock_model("Shop", code: 7)
    out = {}
    out["assign"]   = t { c = Car.new; c.maker = m; [c.maker_id == m.id, c.maker.equal?(m)] }
    out["new"]      = t { Car.new(maker: m).maker_id == m.id }
    out["reassign"] = t { c = Car.new(maker: m); c.maker = nil; c.maker_id }
    out["save"]     = t { c = Car.create!(maker: m); [c.persisted?, c.maker_id == m.id] }
    out["pkey"]     = t { Car.new(shop: s).shop_code }
    out["poly"]     = t { c = Car.new(owner: o); [c.owner_id == o.id, c.owner_type] }
    out["where"]    = t { c = Car.create!(maker_id: m.id); 2.times.map { Car.where(maker: m).count } }
    out["wherepoly"]= t { Car.where(owner: o).count }
    out["stale"]    = t { c = Car.new(maker: m); c.maker_id = 5; c.association(:maker).stale_target? }
    out.each { |k, v| puts "#{k}: #{v}" }
  end
end
