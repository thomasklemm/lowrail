#!/bin/bash
set -eu
root=$(git rev-parse --show-toplevel)
{
  sed -n '/^WALL_QUANTILE = /,/^def ci(c)/p' "$root/script/upstream-bench"
  cat <<'RUBY'
require "json"

ARGV.each do |file|
  puts File.basename(File.dirname(file))
  JSON.parse(File.read(file)).fetch("wall").each do |name, cell|
    rounds = cell.fetch("rounds")
    calls = cell.fetch("calls")
    cpu = wall_cell(rounds, calls)
    raise unless rounds.size == 30 && cpu[:change] == cell.fetch("change")
    elapsed = rounds.map { |r| r.transform_values { |w| { "cpu" => w.fetch("wall") } } }
    c = wall_cell(elapsed, calls)
    claim = c[:claim] && cell.fetch("claim") && cell.dig("jit", "flat")
    printf "%s: %.3f to %.3f us, %+.2f%% [%+.2f, %+.2f], A/A %+.2f%% [%+.2f, %+.2f], claim=%s\n",
      name, c[:base] * 1e6, c[:candidate] * 1e6,
      *[c[:change], *c[:change_ci], c[:aa], *c[:aa_ci]].map { |x| x * 100 }, claim
  end
end
RUBY
} | ruby - "$@"
