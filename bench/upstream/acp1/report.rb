# frozen_string_literal: true

require "json"

def row(*values)
  puts values.map { |v| v.is_a?(Float) ? v.round(3) : v }.join("\t")
end

def read_run(path)
  meta, *windows = File.readlines(path).map { JSON.parse(_1) }
  raise path unless meta.values_at("warmup", "n") == [600, 100] && windows.size == 17
  windows.to_h do |w|
    flat = w.fetch("before") == w.fetch("after")
    warn "Non-flat: #{path} #{w['key']}" unless flat
    [w.fetch("key"), flat ? w.fetch("ir") : nil]
  end
end

root = ARGV.fetch(0)
row "pin", "adapter", "mode", "query", "compile", "visitor residual", "replay", "buffers", "replay-buffers", "shape saving", "replay AA", "single AA", "compile AA", "buffers AA", "compile saving"
Dir["#{root}/queries/*"].sort.each do |dir|
  pin, adapter, mode = File.basename(dir).split("-")
  runs = %w[mixed mixed2 single single2].map { read_run("#{dir}/#{_1}.jsonl") }
  %w[find0 where0 join0 preload0 preload1 preload].each do |query|
    keys = query == "preload" ? %w[preload0 preload1] : [query]
    compile, replay, buffers = %w[compile replay buffers].map do |kind|
      runs.map do |run|
        values = keys.map { run.fetch("#{_1}/#{kind}") }
        values.sum - keys.size * run["empty"] if run["empty"] && values.all?
      end
    end
    unless replay.all?
      row pin, adapter, mode, query, "rejected"
      next
    end
    a, b, c, d = replay
    saving = (a + b - c - d) / 2
    full = compile.take(2).all? && (compile[0] + compile[1]) / 2
    floor = buffers.take(2).all? && (buffers[0] + buffers[1]) / 2
    mean = (a + b) / 2
    row pin, adapter, mode, query, full, full && full - mean, mean, floor, floor && mean - floor, saving, (a - b).abs, (c - d).abs,
      full && (compile[0] - compile[1]).abs, floor && (buffers[0] - buffers[1]).abs, compile.all? && full - compile.last(2).sum / 2
  end
end

row "pin", "app", "mode", "workload", "A", "A2", "AA %", "collector self A", "composite append A", "replay saving", "replay AA", "saving %"
Dir["#{root}/{pages,totals}/*[0m]/*-*.json"].sort.each do |path|
  dir = File.dirname(path)
  a, b = [dir, "#{dir}2"].map { JSON.parse(File.read(File.join(_1, File.basename(path)))) }
  pin = File.basename(dir)[/40$|m$/]
  app, mode = a.values_at("app", "mode")
  replay = JSON.parse(File.read("#{root}/head#{pin}/results.json")).fetch("instructions")
  cost = replay.fetch("#{mode.sub('interpreter', 'interp')} #{app}")
  flat = mode == "interpreter" || cost.dig("jit", "flat")
  a.fetch("workloads").zip(b.fetch("workloads")).each do |w, twin|
    name = w.fetch("workload")
    raise unless name == twin.fetch("workload")
    next unless ["GET articles", "perform SendSingleTriageEmailJob"].include?(name)
    saving = cost.fetch("base") - cost.fetch("candidate") if flat
    spread = (cost.fetch("base1") - cost.fetch("base2")).abs if flat
    unless [w, twin].all? { _1.fetch("jit_flat") && _1.fetch("gc_runs").zero? }
      row pin, app, mode, name, "rejected", nil, nil, nil, nil, saving, spread
      next
    end
    total = w.fetch("ir_per_op")
    other = twin.fetch("ir_per_op")
    cluster, append = [/Arel::Collectors::/, /Arel::Collectors::Composite#<<$/].map do |re|
      w.fetch("methods").select { re.match?(_1.fetch("method")) }.sum { _1.fetch("self_ir_per_op") }
    end
    cluster = append = nil if path.include?("/totals/")
    row pin, app, mode, name, total, other, 100 * (total - other).abs / total, cluster, append, saving, spread, saving && 100 * saving / total
  end
end

row "job", "A", "A2", "head", "AA %", "saving %", "saving Ir"
Dir["#{root}/whole/*"].sort.each do |dir|
  runs = %w[base base2 init].map { JSON.parse(File.read("#{dir}/#{_1}.json")).fetch("workloads").fetch(0) }
  unless runs.all? { _1.fetch("jit_flat") && _1.fetch("gc_runs").zero? }
    row File.basename(dir), "rejected"
    next
  end
  a, b, c = runs.map { _1.fetch("ir_per_op") }
  mean = (a + b) / 2
  row File.basename(dir), a, b, c, 100 * (a - b).abs / mean, 100 * (mean - c) / mean, mean - c
end
