# frozen_string_literal: true

require "json"
require "zlib"

module CensusBudgets
  module_function

  def dispatch(source)
    case source
    when /\A(?:public_)?send[ (]/ then "dynamic send"
    when /\A\w+ = dispatch\[\w+\.class\]/ then "dispatch lookup"
    when /\Adelegate :/ then "delegate"
    when /\bsuperclass\.\w+\z/ then "parent lookup"
    when /\A@handlers\.detect / then "handler search"
    when /\A\w+\([@\w, ]+&block\)\z/ then "block forwarding"
    when /\Asuper\([@\w, ]+\)\z/ then "super forwarding"
    end
  end

  def label(cpu)
    data = JSON.parse(Zlib::GzipReader.open(cpu, &:read))
    raise "expected interpreter label" unless data.fetch("mode") == "interpreter"
    data
  end

  def workloads(data, dir)
    data.fetch("runs").flat_map do |run|
      app = run.fetch("app")
      alloc = JSON.parse(File.read(File.join(dir, "#{app}-interpreter.json")))
      keys = %w[app ruby rails lock_sha256]
      raise "mismatched receipts: #{app}" unless run.fetch_values(*keys) == alloc.fetch_values(*keys)
      sites = alloc.fetch("workloads").to_h { [_1.fetch_values("workload", "kind"), _1.fetch("sites")] }
      run.fetch("workloads").map do |w|
        [run, w, sites.fetch(w.fetch_values("workload", "kind"))]
      end
    end
  end

  def identity(run, w)
    run.fetch_values("app", "ruby", "rails", "adapter", "lock_sha256") + w.fetch_values("workload", "kind", "ops", "warmup")
  end

  def spreads(cpu, data, runs, aa)
    name = data.fetch("label")
    unless aa
      names = ["#{name}2"]
      names << name.delete_suffix("2") if name.end_with?("2")
      paths = names.map { File.join(File.dirname(cpu), "#{_1}-interpreter.json.gz") }.select { File.file?(_1) }
      raise "ambiguous A/A twin; specify --aa FILE" if paths.size > 1
      return if paths.empty?
      aa = paths.first
    end
    twin = label(aa)
    raise "same A/A label" if twin.fetch("label") == name
    raise "different CPU patches" unless data.dig("meta", "patch_sha256") == twin.dig("meta", "patch_sha256")
    totals = {}
    twin.fetch("runs").each do |run|
      run.fetch("workloads").each do |w|
        key = identity(run, w)
        raise "duplicate A/A workload: #{key.inspect}" if totals.key?(key)
        totals[key] = w.fetch("ir_per_op")
      end
    end
    raise "different A/A workload counts" unless totals.size == runs.size
    runs.map do |run, w, _|
      ir = w.fetch("ir_per_op")
      other = totals.delete(identity(run, w)) { raise "unmatched A/A workload: #{run['app']} #{w['workload']}" }
      (other - ir).abs * (100.0 / ir)
    end
  end

  def shares(w, objects, source, priced)
    scale = 100.0 / w.fetch("ir_per_op")
    w.fetch("sites").each do |file, line, method, ir, native, samples|
      next unless file.start_with?("RAILS/")
      ruby = ir * (samples - native).fdiv(samples)
      rule = dispatch(source[file.delete_prefix("RAILS/")][line - 1]&.strip) if line.positive?
      kind = rule ? :ceiling : :unpriced
      budget = rule && ruby
      if priced && method == "ActiveSupport::InheritableOptions#initialize" && line == 108
        kind = :estimate
        rule = "OO1 protected check"
        # The micro includes native work. Apply its fraction before capping at Ruby self.
        budget = [ruby, ir * 719.0 / (5799 - 1612)].min
      end
      yield [file.delete_prefix("RAILS/") + ":#{line}", method, rule, kind], ir * scale, (ir - ruby) * scale, budget && budget * scale
    end
    return unless priced
    w.fetch("methods").each do |file, method, line, self_ir, _|
      next unless method == "ActiveSupport::IsolatedExecutionState.[]"
      key = [file.delete_prefix("RAILS/") + ":#{line + 1}", method, "IES1 unsafe guard deletion", :diagnostic]
      yield key, self_ir * scale, nil, self_ir * scale * 49 / 874.3
    end
    objects.each do |s|
      case s.fetch("class")
      when "Arel::Collectors::Composite"
        key = ["activerecord/lib/arel/collectors/composite.rb:9", "Composite#initialize", "ACP1 simple query"]
        price = 2455
      when "ActiveSupport::MessageEncryptor"
        next unless s.fetch("file").end_with?("/middleware/cookies.rb")
        key = ["activesupport/lib/active_support/messages/rotator.rb:32", "Rotator#read_message", "MEC1 inline catches"]
        price = 1133
      else
        next
      end
      yield [*key, :estimate], nil, nil, s.fetch("objects_per_op") * price * scale
    end
  end

  def report(cpu, dir, repo, limit = nil, aa: nil)
    data = label(cpu)
    runs = workloads(data, dir)
    noise = spreads(cpu, data, runs, aa)
    warn "no A/A twin; above_aa is NA" unless noise
    pin = runs.map { |run, _, _| run.values_at("rails", "ruby") }.uniq
    raise "expected one Rails and Ruby pin" unless pin.one?
    rails, ruby = pin.first
    raise "invalid Rails revision" unless /\A\h{40}\z/.match?(rails)
    source = Hash.new do |files, file|
      files[file] = IO.popen(["git", "-C", repo, "show", "#{rails}:#{file}"], &:readlines)
      raise "missing #{rails}:#{file}" unless $?.success?
      files[file]
    end
    priced = rails.start_with?("439aad5ac9") && ruby.include?("a704b7cd95")
    warn "no per-call controls for this pin" unless priced
    totals = Hash.new { |h, key| h[key] = [nil, nil, Hash.new(0.0)] }
    runs.each_with_index do |(_, w, objects), i|
      shares(w, objects, source, priced) do |key, cost, native, budget|
        row = totals[key]
        row[0] = row[0].to_f + cost if cost
        row[1] = row[1].to_f + native if native
        row[2][i] += budget if budget
      end
    end
    puts %w[kind budget_% max_% above_aa positive workloads self_% native_% rule site method max_workload].join("\t")
    order = %i[ceiling estimate diagnostic unpriced]
    rows = totals.sort_by { |key, (_, _, budgets)| [order.index(key.last), -budgets.values.sum, key.first] }
    mean = ->(v) { v ? format("%.4f", v / runs.size) : "NA" }
    rows.first(limit || rows.size).each do |(site, method, rule, kind), (cost, native, budgets)|
      i, peak = budgets.max_by { |_, v| v }
      workload = "#{runs[i][0]['app']} #{runs[i][1]['workload']}" if peak&.positive?
      above = budgets.count { |j, v| v > noise[j] } if noise && kind == :ceiling
      puts [kind, rule ? mean.call(budgets.values.sum) : "NA", peak ? format("%.4f", peak) : "NA", above || "NA",
        rule ? budgets.values.count(&:positive?) : "NA", runs.size, mean.call(cost), mean.call(native), rule || "NA",
        site, method, workload || "NA"].join("\t")
    end
  end
end
