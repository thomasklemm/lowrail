$VERBOSE = nil
require "database_helper"; require "models"
Pen.create!(name: "Pilot", price: 1, color: "red"); Pen.create!(name: "Bic", price: 1, color: "blue")
def t(n) = puts("#{n}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message.lines.first.strip[0, 70]}"; end}")
class Defaults < Hash; def initialize(c = "blue") = (super(); self[:color] = c); end
class Required < Hash; def initialize(c) = (super(); self[:color] = c); end
t("defaults") { Pen.where(Defaults.new("red")).map(&:color) }
t("required") { Pen.where(Required.new("red")).map(&:color) }
t("singleton") { h = { label: "Pilot" }; def h.stringify_keys = super.transform_keys { |k| k == "label" ? "name" : k }; Pen.where(h).map(&:color) }
t("limit") { Pen.eager_load(:pen_caps).order(:id).limit(1).map(&:color) }
