$VERBOSE = nil
require "database_helper"; require "models"
class PlainPen < ActiveRecord::Base; self.table_name = "pens"; end
Pen.create!(name: "Pilot", price: 1, color: "red")
class OldClone < Hash; def initialize_clone(source) = super; end
def t(n) = puts("#{n}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message.lines.first.strip[0, 90]}"; end}")
t("string table, plain") { PlainPen.where("pens" => { [:id, :color] => [[1, "red"]] }).map(&:color) }
t("string table, Pen") { Pen.where("pens" => { [:id, :color] => [[1, "red"]] }).map(&:color) }
t("symbol table, Pen") { Pen.where(pens: { [:id, :color] => [[1, "red"]] }).map(&:color) }
t("one-argument initialize_clone") { Pen.where(OldClone[name: "Pilot"]).map(&:name) }
