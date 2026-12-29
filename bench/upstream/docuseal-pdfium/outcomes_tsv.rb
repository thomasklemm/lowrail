require "json"
runs = %w[r4010-rails81 r4010-main r4010-interp r4010-yjit r4010-interpW r410-interp r410-yjit r410-zjit r410-interpW]
base = ARGV[0]
data = runs.to_h { |r| [r, Dir["#{base}/#{r}/outcomes.json*"].map { JSON.parse(File.read(_1))["tests"] }.reduce({}, :merge)] }
tests = data.values.flat_map(&:keys).uniq.sort
puts (["test"] + runs).join("\t")
tests.each { |t| puts ([t] + runs.map { data[_1].dig(t, "result") || "-" }).join("\t") }
