$VERBOSE = nil
require "database_helper"; require "models"
id = Pen.create!(name: "Pilot", price: 1, color: "red").id
class Filter < Hash; def stringify_keys = transform_keys { |k| k == :title ? "name" : k.to_s }; end
def t(n) = puts("#{n}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message.lines.first.strip[0, 70]}"; end}")
t("filter, empty tuples") { Pen.where(Filter[[:id, :color] => [], title: "Pilot"]).actables.to_a }
t("filter, tuples") { Pen.where(Filter[[:id, :color] => [[id, "red"]], title: "Pilot"]).map(&:name) }
t("indifferent, tuples") { Pen.where({ [:id, :color] => [[id, "red"]], name: "Pilot" }.with_indifferent_access).map(&:name) }
t("caller hash kept") { h = { [:id, :color] => [[id, "red"]], name: "Pilot" }; Pen.where(h).to_a; h.size }
t("overlapping new") { Pen.where([:id, :color] => [[1, "red"]], color: "blue").new.color }
