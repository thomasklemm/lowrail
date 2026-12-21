# frozen_string_literal: true

h = { a: 0, b: 7, c: 1, d: 6, e: 2, f: 5, g: 3, i: 4 }.freeze
e = h.each
rest = proc { |a, b, *c| b }
UpstreamBench.report("fixed") { h.flat_map { |a, b| b } }
UpstreamBench.report("literal-rest") { h.flat_map { |a, b, *c| b } }
UpstreamBench.report("proc-rest") { h.flat_map(&rest) }
UpstreamBench.report("filter_map") { h.filter_map { |a, b| b } }
UpstreamBench.report("count") { h.count { |a, b| b } }
UpstreamBench.report("find_all-none") { h.find_all { |a, b| false } }
UpstreamBench.report("find_all-half") { h.find_all { |a, b| b.odd? } }
UpstreamBench.report("find_all-all") { h.find_all { |a, b| true } }
UpstreamBench.report("sum") { h.sum { |a, b| b } }
UpstreamBench.report("find_index-miss") { h.find_index { |a, b| b == 9 } }
UpstreamBench.report("find_index-first") { h.find_index { |a, b| b == 0 } }
UpstreamBench.report("min_by") { h.min_by { |a, b| b } }
UpstreamBench.report("max_by") { h.max_by { |a, b| b } }
UpstreamBench.report("minmax_by") { h.minmax_by { |a, b| b } }
UpstreamBench.report("hash-reject") { h.reject { |a, b| b.odd? } }
UpstreamBench.report("enum-reject") { e.reject { |a, b| b.odd? } }
UpstreamBench.report("partition") { h.partition { |a, b| b.odd? } }
UpstreamBench.report("group_by") { h.group_by { |a, b| b.odd? } }
