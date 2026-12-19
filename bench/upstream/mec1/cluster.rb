# frozen_string_literal: true

require "json"
require "zlib"

dir = File.expand_path("../../../docs/upstream/data/rails-main-census-14/labels", __dir__)
%w[interpreter yjit].each do |mode|
  %w[c14m c14m2].each do |label|
    runs = JSON.parse(Zlib.gunzip(File.binread("#{dir}/#{label}-#{mode}.json.gz"))).fetch("runs")
    rows = runs.flat_map do |run|
      run.fetch("workloads").select { _1.fetch("jit_flat") }.map do |w|
        methods = w.fetch("methods").select { /MessageEncryptor(\.|#)/.match?(_1[1]) }
        [run["app"], w["workload"], methods.to_h { |_, name, _, ir, _| [name, 100.0 * ir / w.fetch("ir_per_op")] }]
      end
    end
    puts [mode, label, rows.size].join("\t")
    rows.flat_map { _3.keys }.uniq.sort.each do |name|
      puts [name, rows.sum { _3.fetch(name, 0) } / rows.size].join("\t")
    end
    rows.each { |app, workload, shares| puts [app, workload, shares.values.sum].join("\t") }
  end
end
