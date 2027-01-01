# frozen_string_literal: true

# ruby percall_sql.rb OLD.json NEW.json  Cases whose SQL, query count or result differ.
require "json"
old, new = ARGV.first(2).map { |f| JSON.parse(File.read(f)).fetch("cases").to_h { [_1["case"], _1] } }
norm = ->(list) { (list || []).map { _1.gsub(/'\d{4}-\d\d-\d\d \d\d:\d\d:\d\d(\.\d+)?'/, "TIME") } }
old.each do |name, a|
  b = new[name] or next
  x, y = norm.(a["sql"]), norm.(b["sql"])
  puts "VALUE #{name}\n  - #{a["sample"]}\n  + #{b["sample"]}" if a["value"] != b["value"]
  puts "ERROR #{name}: #{a["error"]} | #{b["error"]}" if a["error"] || b["error"]
  next if x == y
  puts "SQL #{name}: #{x.size} -> #{y.size} queries"
  (x - y).each { puts "  - #{_1[0, 700]}" }
  (y - x).each { puts "  + #{_1[0, 700]}" }
end
