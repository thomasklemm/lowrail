# frozen_string_literal: true

require "json"

# Apply upstream-bench's estimator to monotonic time, including the wait for PostgreSQL.
def median(values)
  sorted = values.sort
  (sorted[(sorted.size - 1) / 2] + sorted[sorted.size / 2]) / 2.0
end

def interval(rows)
  rng = Random.new(1)
  samples = Array.new(5000) { median(Array.new(rows.size) { rows.sample(random: rng) }.flatten) }.sort
  [median(rows.flatten), samples[124], samples[4875]].map { ((Math.exp(_1) - 1) * 100).round(2) }
end

ARGV.each do |file|
  JSON.parse(File.read(file)).fetch("wall").each do |name, cell|
    rounds = cell.fetch("rounds").map do |row|
      row.transform_values do |windows|
        values = windows.fetch("wall").sort
        Math.log(values[((values.size - 1) * cell.fetch("quantile")).round] / cell.fetch("calls"))
      end
    end
    raise unless rounds.size == 30
    base = median(rounds.map { (_1.fetch("base") + _1.fetch("base2")) / 2 })
    candidate = median(rounds.map { _1.fetch("candidate") })
    aa = interval(rounds.map { [_1.fetch("base2") - _1.fetch("base")] })
    change = interval(rounds.map { [_1.fetch("candidate") - _1.fetch("base"), _1.fetch("candidate") - _1.fetch("base2")] })
    puts "#{File.basename(File.dirname(file))} #{name} µs: #{[base, candidate].map { (Math.exp(_1) * 1e6).round(3) }} change % #{change} A/A % #{aa} JIT-flat #{cell.dig('jit', 'flat').inspect}"
  end
end
