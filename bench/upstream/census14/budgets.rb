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

  def workloads(cpu, dir)
    data = JSON.parse(Zlib::GzipReader.open(cpu, &:read))
    raise "expected interpreter label" unless data.fetch("mode") == "interpreter"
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

  def report(cpu, dir, repo, limit = nil)
    runs = workloads(cpu, dir)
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
    totals = Hash.new { |h, key| h[key] = [nil, nil, nil, 0] }
    runs.each do |_, w, objects|
      shares(w, objects, source, priced) do |key, cost, native, budget|
        row = totals[key]
        [cost, native, budget].each_with_index { |v, i| row[i] = row[i].to_f + v if v }
        row[3] += 1 if budget&.positive?
      end
    end
    puts %w[kind budget_% self_% native_% positive workloads rule site method].join("\t")
    order = %i[ceiling estimate diagnostic unpriced]
    rows = totals.sort_by { |key, (_, _, budget, _)| [order.index(key.last), -budget.to_f, key.first] }
    rows.first(limit || rows.size).each do |(site, method, rule, kind), (cost, native, budget, reach)|
      means = [budget, cost, native].map { _1 ? format("%.4f", _1 / runs.size) : "NA" }
      puts [kind, *means, rule ? reach : "NA", runs.size, rule || "NA", site, method].join("\t")
    end
  end
end
