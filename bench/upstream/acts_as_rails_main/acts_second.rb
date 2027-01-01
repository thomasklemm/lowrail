$VERBOSE = nil
require "database_helper"
if ENV["FOREIGN"] == "1" then require "active_record/relation"; ActiveRecord::Relation.prepend(Module.new { def _where!(*a) = super }); end
require "models"
Pen.create!(name: "red pen", price: 1, color: "red")
def t(n) = puts("#{n}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message.lines.first.strip[0, 70]}"; end}")
t("empty tuples, actables") { Pen.where([:id, :color] => [], name: "red pen").actables.to_a }
t("tuples and name") { Pen.where([:id, :color] => [[Pen.first.id, "red"]], name: "red pen").map(&:name) }
t("where name") { Pen.where(name: "red pen").map(&:name) }
