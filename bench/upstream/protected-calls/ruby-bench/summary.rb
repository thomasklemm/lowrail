# ruby summary.rb cg|wall DIR [--markdown]
#   cg:   Ir per iteration (Callgrind totals of the collected window / PCC_ITRS) per benchmark, mode and process;
#         delta = mean(pcc1 processes) / mean(base processes) - 1 with a 95% Welch interval (df = min(n) - 1);
#         A/A = (max - min) / mean over the base processes (and over the PCC1 processes).
#   wall: per process, the median of its timed iterations. Per round r, d_r = pcc1_r / base-a_r - 1 and
#         aa_r = base-b_r / base-a_r - 1; reported: mean over rounds with a 95% t-interval. The base of the pcc1 delta
#         is base-a only, so delta and A/A share their denominator. JIT-flat gate (ZJIT and YJIT), as script/census --wall:
#         a process passes when its JIT counters (pcc_harness.rb) don't move over the last six warm-up iterations and
#         the timed ones; a round counts only when all three arms pass. Where no round passes, the rounds whose timed
#         iterations alone are flat are reported, with gate "timed only"; where none is, all rounds, with gate "none".
require "json"

kind, dir = ARGV
md = ARGV.include?("--markdown")
T95 = { 1 => 12.71, 2 => 4.303, 3 => 3.182, 4 => 2.776, 5 => 2.571, 6 => 2.447, 7 => 2.365, 8 => 2.306, 9 => 2.262,
        10 => 2.228, 11 => 2.201, 12 => 2.179, 13 => 2.160, 14 => 2.145, 15 => 2.131, 19 => 2.093, 29 => 2.045 }
def t95(df) = T95[df] || T95.select { _1 <= df }.max_by(&:first)&.last || 12.71
def mean(a) = a.sum / a.size.to_f
def median(a) = (s = a.sort; s.size.odd? ? s[s.size / 2] : (s[s.size / 2 - 1] + s[s.size / 2]) / 2.0)
def ci(a)
  return [mean(a), Float::NAN, Float::NAN] if a.size < 2
  m = mean(a); sd = Math.sqrt(a.sum { (_1 - m)**2 } / (a.size - 1)); h = t95(a.size - 1) * sd / Math.sqrt(a.size)
  [m, m - h, m + h]
end
def pct(x) = x.nan? ? "n/a" : format("%+.3f%%", 100 * x)
ORDER = %w[railsbench lobsters shipit rubocop liquid-render liquid-c]
MODES = %w[interp zjit yjit]
rows = []

def cg_total(path)
  line = File.foreach(path).find { _1.start_with?("totals: ") } or raise "no totals in #{path}"
  Integer(line.split.fetch(1))
end

case kind
when "cg"
  # The dumps are archived in cg-dumps.tar.xz next to DIR; DIR/totals.tsv keeps each dump's Callgrind total.
  totals = File.exist?(File.join(dir, "totals.tsv")) &&
           File.readlines(File.join(dir, "totals.tsv")).filter_map { p, t = _1.chomp.split("\t"); [p, Integer(t)] if t }
  ORDER.product(MODES).each do |b, m|
    d = File.join(dir, "#{b}-#{m}")
    next unless Dir.exist?(d)
    ir = {}
    meta = {}
    Dir[File.join(d, "*.json")].sort.each do |j|
      arm = File.basename(j, ".json")
      js = JSON.parse(File.read(j))
      # The client-request dump (.cg.1) holds the collected window; the exit dump after STOP_INSTRUMENTATION is ~0.
      if totals
        t = totals.select { |p, _| p.start_with?("cg/#{b}-#{m}/#{arm}.cg") }.map(&:last)
        next if t.empty?
        ir[arm] = t.sum / js["itrs"].to_f
      else
        dumps = Dir[File.join(d, "#{arm}.cg*")].reject { File.zero?(_1) }
        next if dumps.empty?
        ir[arm] = dumps.sum { cg_total(_1) } / js["itrs"].to_f
      end
      meta[arm] = js
    end
    base = ir.select { |k, _| k.start_with?("base") }.values; pcc = ir.select { |k, _| k.start_with?("pcc1") }.values
    next if base.size < 2 || pcc.size < 2
    bm = mean(base); pm = mean(pcc)
    var = ->(a) { mu = mean(a); a.sum { (_1 - mu)**2 } / (a.size - 1) }
    se = Math.sqrt(var[base] / base.size + var[pcc] / pcc.size)
    df = [base.size, pcc.size].min - 1 # conservative Welch degrees of freedom
    h = t95(df) * se / bm
    jit = meta.sort.map { |_, js| (js["jit_delta"] || {}).values_at("zjit_compiled_iseqs", "yjit_compiled_iseqs").compact.sum }
    rows << { bench: b, mode: m, n_base: base.size, n_pcc1: pcc.size, base: bm, pcc1: pm, delta: pm / bm - 1,
              ci: [pm / bm - 1 - h, pm / bm - 1 + h], aa_base: (base.max - base.min) / bm, aa_pcc1: (pcc.max - pcc.min) / pm,
              sd_base: Math.sqrt(var[base]) / bm, arms: ir, compiled_iseqs_in_window: jit }
  end
  if md
    puts "| benchmark | mode | n | base Ir/itr | PCC1 Ir/itr | delta [95%] | A/A: base range | PCC1 range |"
    puts "| --- | --- | --- | ---: | ---: | --- | ---: | ---: |"
    rows.each do |r|
      puts "| #{r[:bench]} | #{r[:mode]} | #{r[:n_base]}+#{r[:n_pcc1]} | #{format("%.4g", r[:base])} | #{format("%.4g", r[:pcc1])} | " \
           "#{pct(r[:delta])} [#{pct(r[:ci][0])}, #{pct(r[:ci][1])}] | #{format("%.3f%%", 100 * r[:aa_base])} | " \
           "#{format("%.3f%%", 100 * r[:aa_pcc1])} |"
    end
  else
    puts JSON.pretty_generate(rows)
  end
when "wall"
  ORDER.product(MODES).each do |b, m|
    d = File.join(dir, "#{b}-#{m}")
    next unless Dir.exist?(d)
    procs = Dir[File.join(d, "r*-*.json")].to_h do |f|
      j = JSON.parse(File.read(f))
      timed = j["jit_deltas"].all? { |h| h.values.all?(&:zero?) }
      flat = timed && j["warm_jit"].last(7).uniq.size <= 1
      [File.basename(f, ".json"), { med: median(j["times"]), flat: flat, timed_flat: timed, gc: j["gc_count"] }]
    end
    rounds = procs.keys.map { _1[/\Ar\d+/] }.uniq.sort
    complete = rounds.select { |r| %w[base-a base-b pcc1].all? { procs.key?("#{r}-#{_1}") } }
    flat = complete.select { |r| %w[base-a base-b pcc1].all? { procs["#{r}-#{_1}"][:flat] } }
    timed_flat = complete.select { |r| %w[base-a base-b pcc1].all? { procs["#{r}-#{_1}"][:timed_flat] } }
    # Strict gate first; where no round passes it, the rounds whose timed iterations are flat, marked as such.
    gate = m == "interp" ? "-" : (flat.any? ? "census" : (timed_flat.any? ? "timed only" : "none"))
    use = m == "interp" ? complete : (flat.any? ? flat : (timed_flat.any? ? timed_flat : complete))
    next if use.empty?
    d_r = use.map { procs["#{_1}-pcc1"][:med] / procs["#{_1}-base-a"][:med] - 1 }
    aa_r = use.map { procs["#{_1}-base-b"][:med] / procs["#{_1}-base-a"][:med] - 1 }
    base_ms = 1000 * mean(use.map { procs["#{_1}-base-a"][:med] })
    pcc_ms = 1000 * mean(use.map { procs["#{_1}-pcc1"][:med] })
    rows << { bench: b, mode: m, gate: gate, rounds: use.size, complete: complete.size, flat_pass: flat.size,
              timed_flat_pass: timed_flat.size, base_ms: base_ms,
              pcc1_ms: pcc_ms, delta: ci(d_r), aa: ci(aa_r), d_r: d_r, aa_r: aa_r }
  end
  if md
    puts "| benchmark | mode | gate | rounds used / run | base ms | PCC1 ms | delta [95%] | A/A base [95%] |"
    puts "| --- | --- | --- | --- | ---: | ---: | --- | --- |"
    rows.each do |r|
      dm, dl, dh = r[:delta]; am, al, ah = r[:aa]
      puts "| #{r[:bench]} | #{r[:mode]} | #{r[:gate]} | #{r[:rounds]} / #{r[:complete]} | " \
           "#{format("%.1f", r[:base_ms])} | #{format("%.1f", r[:pcc1_ms])} | #{pct(dm)} [#{pct(dl)}, #{pct(dh)}] | " \
           "#{pct(am)} [#{pct(al)}, #{pct(ah)}] |"
    end
  else
    puts JSON.pretty_generate(rows)
  end
end
