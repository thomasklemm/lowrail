# Boots the CASA census copy and runs its workloads N times, printing the full backtrace (and receiver/args where
# possible) of the first TypeError raised anywhere. Run inside the copy's bundle (casa_trace.sh does that).
#   bundle exec ruby [--zjit ...] casa_trace.rb [N]
require File.expand_path("../../census/harness", __dir__)
RailsCensus.boot("casa")
n = Integer(ARGV.fetch(0, "30"))
$seen = 0
TracePoint.new(:raise) do |tp|
  e = tp.raised_exception
  next unless e.is_a?(TypeError) && e.message.include?("into Hash")
  $seen += 1
  next if $seen > 2
  warn "TYPEERROR #{e.message}", *e.backtrace.first(40).map { "  #{_1}" }
end.enable
ops = RailsCensus.workloads("casa")
n.times do |i|
  ops.each do |op|
    op.call.call
  rescue => err
    warn "iter #{i} #{op.name}: #{err.class}: #{err.message[0, 120]}"
  ensure
    RailsCensus.reset_side_effects
  end
end
warn "TypeErrors seen: #{$seen}"
