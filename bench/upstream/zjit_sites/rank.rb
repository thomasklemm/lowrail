# frozen_string_literal: true

require "json"
require_relative "windows"

module ZjitSites
  module_function

  def check(counts, stock: false)
    sums = Hash.new(0)
    counts.each do |key, n|
      next unless key.start_with?("site:")
      sums[key.split(":", 3)[1]] += n
    end
    # Trampolines without a compiled Ruby instruction have only a global counter.
    globals = counts.select { |k, _| k.match?(/\A(?:exit_|(?:send|getivar|setivar|definedivar)_fallback_)/) }
    %w[exit_function_stub_not_profiled exit_compile_error].each { |k| globals.delete(k) }
    if !stock && counts.key?("ccall_rb_vm_getinstancevariable")
      raise "generic reads" unless sums["helper_getivar"] == counts.fetch("ccall_rb_vm_getinstancevariable")
      sums.delete("helper_getivar")
    end
    unless stock ? sums.empty? : sums == globals
      raise "unreconciled sites: #{(sums.keys | globals.keys).select { sums[_1] != globals[_1] }}"
    end
    %w[send getivar setivar definedivar exit].each do |kind|
      prefix, total = kind == "exit" ? ["exit_", "side_exit_count"] : ["#{kind}_fallback_", "dynamic_#{kind}_count"]
      raise total unless counts.sum { |k, n| k.start_with?(prefix) ? n : 0 } == counts.fetch(total)
    end
    raise "send_count" unless counts.fetch("send_count") == counts.fetch("optimized_send_count") + counts.fetch("dynamic_send_count")
  end

  def flat?(row)
    warm = row.fetch("warm")
    warm.size >= 2 && [*warm.last(2), row.fetch("measured")].all? { |s| GATE.all? { s.fetch(_1.to_s).zero? } }
  end

  def pairs(twins, app, stock: false)
    same = twins.map { _1.except("pid", "boot", "workloads") }.uniq.one?
    raise "mismatched twins: #{app}" unless same && twins.map { _1.fetch("pid") }.uniq.size == 2
    twins.map { _1.fetch("workloads") }.transpose.each do |pair|
      raise "unpaired workload" unless pair.map { _1.fetch_values("workload", "kind", "ops") }.uniq.one?
      pair.each do |row|
        [*row.fetch("warm"), row.fetch("measured")].each do |s|
          raise "OOM" unless s.fetch("compile_error_out_of_memory").zero?
        end
        check(row.fetch("counts"), stock: stock)
      end
      yield pair if pair.first.fetch("workload").match?(/\A(GET|POST|PUT|PATCH|DELETE|HEAD) /)
    end
  end

  def sites(counts)
    reads = Hash.new(0)
    counts.each do |key, n|
      next unless key.start_with?("site:")
      _, reason, site = key.split(":", 3)
      if reason == "helper_getivar"
        reads[site] += n
      else
        reads[site] -= n if reason.start_with?("getivar_fallback_")
        yield key, n
      end
    end
    return unless counts.key?("ccall_rb_vm_getinstancevariable")
    # Shape dispatch can emit a generic read without a stock fallback reason.
    reads.each do |site, n|
      raise "more reasons than reads at #{site}" if n.negative?
      yield "site:getivar_without_reason:#{site}", n if n.positive?
    end
  end

  def rank(dirs, diagnostic: false, cohort: nil, output: $stdout)
    files = dirs.map { |dir| Dir.children(dir).grep(/-zjit\.json\z/).sort }
    raise "need matching A/A files" unless files.size == 2 && files.uniq.one? && !files.first.empty?
    totals = Hash.new { |h, k| h[k] = [0, 0, []] }
    requests = sends = accepted = 0
    pin = nil
    files.first.each do |file|
      twins = dirs.map { JSON.parse(File.read(File.join(_1, file))) }
      app = twins.first.fetch("app")
      raise "wrong app file" unless file == "#{app}-zjit.json"
      twins.each do |t|
        build = t.fetch_values("binary", "revision", "rails", "warmup")
        pin ||= build
        raise "mixed pins" unless pin == build
        raise "OOM" unless t.fetch("boot").fetch("compile_error_out_of_memory").zero?
      end
      pairs(twins, app) do |pair|
        flat = pair.all? { flat?(_1) }
        warn "#{app} #{pair.first['workload']}: #{flat ? 'flat' : 'reject'}"
        next unless flat || diagnostic
        next if cohort && !cohort.include?([app, pair.first.fetch("workload")])
        accepted += 1
        pair.each_with_index do |row, i|
          requests += row.fetch("ops")
          sends += row.fetch("counts").fetch("send_count")
          sites(row.fetch("counts")) do |key, n|
            next unless key.match?(%r{@(?:RAILS|GEM)/})
            total = totals[key]
            total[i] += n
            total[2] << app unless total[2].include?(app)
          end
        end
      end
    end
    warn "#{accepted} workloads, #{requests} requests, #{sends} compiled sends"
    output.puts "cohort\treason\tsite\tA/request\tA2/request\tmean/request\tper 100 sends\tapps"
    totals.sort_by { |key, (a, b, _)| [-(a + b), key] }.each do |key, (a, b, apps)|
      output.puts [diagnostic ? "screen" : "flat", *key.split(":", 3).drop(1), (2.0 * a / requests).round(4), (2.0 * b / requests).round(4),
        (a + b).fdiv(requests).round(4), (100.0 * (a + b) / sends).round(6), apps.join(",")].join("\t")
    end
  end
end

if $PROGRAM_NAME == __FILE__
  diagnostic = ARGV.delete("--screen")
  ZjitSites.rank(ARGV, diagnostic: diagnostic)
end
