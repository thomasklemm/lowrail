# Compares two RF1 probe outputs with Mime::Type addresses and @hash normalized: ruby probe_diff.rb BASE.json BRANCH.json
require "json"
norm = ->(s) { s.gsub(/:0x\h+/, "").gsub(/@hash=-?\d+,? ?/, "") }
a, b = ARGV.map { |f| JSON.parse(File.read(f))["results"].to_h { |k, v| [norm.(k), norm.(JSON.generate(v))] } }
raise "different case sets" unless a.keys.sort == b.keys.sort
diff = a.keys.reject { a[_1] == b[_1] }
puts "#{a.size} results, #{diff.size} differ"
diff.each { |k| puts "#{k}\n  base:   #{a[k]}\n  branch: #{b[k]}" }
