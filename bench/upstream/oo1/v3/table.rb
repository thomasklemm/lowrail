# OO1 round 3 table: whole-request Ir and objects per request from lane.sh output, with the A/A and the prediction.
#   ruby table.rb OUT [--json]
# Ir per request = (window dump - seam dump) / N, from each dump's trailing totals line; "outside malloc" leaves out
# the self Ir inside glibc's malloc.c (malloc_ir.sh), whose cost per call depends on the boot's heap layout.
# Change = mean(head1, head2) / mean(base1, base2) - 1. A/A = the larger of |base1 - base2| and |head1 - head2| over
# the mean of the pair. A change counts only when every process passed the JIT-flat gate and |change| > 2 x A/A.
# Prediction: protected calls per request (v2/counts) x Ir saved per protected call (v2/body's Callgrind cells).
require "json"

out = ARGV.fetch(0)
CALLS = Dir[File.expand_path("../v2/counts/*.tsv", __dir__)].flat_map { |f| File.readlines(f).map { _1.split("\t") } }
  .to_h { |name, _reads, calls| [name, Float(calls)] }
# Per protected call: the mean of the controller read's saving over its 3 calls and the view read's over its 4.
PER_CALL = { ["interpreter", "4.0.10-zjit"] => ((5350 - 4652) / 3.0 + (8959 - 8025) / 4.0) / 2,
             ["yjit", "4.0.10-zjit"] => ((3618 - 3452) / 3.0 + (6566 - 6338) / 4.0) / 2,
             ["zjit", "4.0.10-zjit"] => ((5108 - 3925) / 3.0 + (8205 - 6650) / 4.0) / 2,
             ["zjit", "master-0d399335b7"] => ((5138 - 3961) / 3.0 + (8208 - 6662) / 4.0) / 2 }.freeze
HEAD = "a8d730f34b0c3ea1321034cb8710c9a883e25734"

TOTALS = {}
# [total Ir, Ir inside malloc.c] of one dump.
def dump_ir(path)
  dir = File.dirname(path, 2)
  TOTALS[dir] ||= if File.exist?(File.join(dir, "totals.tsv"))
    File.readlines(File.join(dir, "totals.tsv")).to_h { |l| f, t, m = l.chomp.split("\t"); [f, [Integer(t), Integer(m)]] }
  else
    {}
  end
  TOTALS[dir][path.delete_prefix("#{dir}/")] ||=
    [Integer(File.read(path).scan(/^totals: (\d+)/).last&.first || abort("no totals in #{path}")),
     Integer(`#{File.join(__dir__, "malloc_ir.sh")} #{path}`)]
end

rows = []
Dir[File.join(out, "*-*-*/")].sort.each do |dir|
  runs = %w[base1 head1 head2 base2].to_h do |run|
    json = File.join(dir, "#{run}.json")
    [run, File.exist?(json) ? JSON.parse(File.read(json)) : nil]
  end
  next unless runs.values.all?
  first = runs["base1"]
  ruby = File.basename(dir)[/4\.0\.10-zjit|master-0d399335b7/]
  first["results"].each_with_index do |r, i|
    cell = runs.to_h do |run, d|
      x = d["results"][i]
      raise "workload order differs in #{dir}" unless x["workload"] == r["workload"]
      w, s = [x["window_dump"], x["seam_dump"]].map { dump_ir(File.join(dir, "#{run}.cg.#{d["pid"]}.#{_1}")) }
      [run, { ir: (w[0] - s[0]).fdiv(x["n"]), malloc: (w[1] - s[1]).fdiv(x["n"]), objects: x["objects_per_request"],
        gate: x["gate"], public: d["get_public"], sha: d["sha"] }]
    end
    sham = cell["head1"][:sha] != HEAD
    raise "#{dir}: base and head mixed up" unless sham || (%w[base1 base2].none? { cell[_1][:public] } && %w[head1 head2].all? { cell[_1][:public] })
    measure = lambda do |f|
      v = cell.transform_values(&f)
      b = (v["base1"] + v["base2"]) / 2
      h = (v["head1"] + v["head2"]) / 2
      { base: b, head: h, change: h / b - 1, aa: [(v["base1"] - v["base2"]).abs / b, (v["head1"] - v["head2"]).abs / h].max,
        runs: v.transform_values(&:round) }
    end
    whole = measure.(->(c) { c[:ir] })
    outside = measure.(->(c) { c[:ir] - c[:malloc] })
    calls = CALLS.fetch("#{first["app"]} #{r["workload"]}", nil)
    per_call = PER_CALL.fetch([first["mode"], ruby])
    flat = cell.values.all? { %w[pass n/a].include?(_1[:gate]) }
    rows << { dir: File.basename(dir), app: first["app"], workload: r["workload"], mode: first["mode"], ruby: ruby,
      head: cell["head1"][:sha][0, 10], sham: sham, calls: calls, whole: whole, outside: outside,
      malloc: cell.transform_values { _1[:malloc].round },
      predicted_saved: calls && calls * per_call, predicted: calls && -calls * per_call / whole[:base],
      objects: cell.transform_values { _1[:objects] }, flat: flat,
      claim: flat && whole[:change].abs > 2 * whole[:aa], claim_outside: flat && outside[:change].abs > 2 * outside[:aa] }
  end
end

if ARGV.include?("--json")
  puts JSON.pretty_generate(rows)
  exit
end
pct = ->(x) { format("%+.2f%%", 100 * x).sub("-", "−") }
num = ->(x) { x.round.abs.to_s.reverse.scan(/\d{1,3}/).join(",").reverse.then { x.round.negative? ? "−#{_1}" : _1 } }
cell = ->(m, claim) { "#{claim ? "**#{pct.(m[:change])}**" : pct.(m[:change])} (A/A #{format("%.2f", 100 * m[:aa])}%)" }
puts "| Workload | Mode | calls | Ir per request, base → head | whole request | outside malloc | saved outside malloc (predicted) | predicted | objects base / head | gate |"
puts "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |"
rows.sort_by { [_1[:app], _1[:workload], %w[interpreter yjit zjit].index(_1[:mode]), _1[:ruby]] }.each do |r|
  mode = { "interpreter" => "no JIT", "yjit" => "YJIT", "zjit" => "ZJIT" }.fetch(r[:mode])
  mode += r[:ruby].start_with?("master") ? " (master)" : " (4.0.10)"
  mode += ", sham #{r[:head]}" if r[:sham]
  extra = r[:dir].split(r[:ruby], 2).last.delete_prefix("-")
  mode += " [#{extra}]" unless extra.empty?
  objs = r[:objects].values_at("base1", "base2").uniq.map { format("%g", _1) }.join("/") + " / " +
    r[:objects].values_at("head1", "head2").uniq.map { format("%g", _1) }.join("/")
  saved = r[:outside][:base] - r[:outside][:head]
  puts "| #{r[:app]} `#{r[:workload]}` | #{mode} | #{r[:calls]&.round || "–"} | #{num.(r[:whole][:base])} → #{num.(r[:whole][:head])} | " \
    "#{cell.(r[:whole], r[:claim])} | #{cell.(r[:outside], r[:claim_outside])} | " \
    "#{num.(saved)} (#{r[:predicted_saved] ? num.(r[:predicted_saved]) : "–"}) | #{r[:predicted] ? pct.(r[:predicted]) : "–"} | " \
    "#{objs} | #{r[:flat] ? "flat" : "not JIT-flat"} |"
end
