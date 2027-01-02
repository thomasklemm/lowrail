require "active_support"; require "active_support/continuous_integration"; require "stringio"
[0.2, 0.5].each do |s|
  t = 8.times.map do
    ci = ActiveSupport::ContinuousIntegration.new; o = $stdout; $stdout = StringIO.new
    a = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    begin
      ci.group("Checks", parallel: 2) { step "a", "sleep #{s}"; step "b", "sleep #{s}" }
    ensure
      $stdout = o
    end
    (Process.clock_gettime(Process::CLOCK_MONOTONIC) - a).round(3)
  end
  puts "sleep #{s}: #{t.minmax.inspect} #{t.inspect}"
end
