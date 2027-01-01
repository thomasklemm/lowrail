require_relative "../lib/harness"

# ruby-bench harness for lockstep.rb (copy to harness/lockstep.rb): runs one iteration each time the controller
# sends a byte on LOCKSTEP_IN and answers with that iteration's numbers on LOCKSTEP_OUT, so that several warm
# processes take turns iteration by iteration.
LOCKSTEP_IN = IO.for_fd(Integer(ENV.fetch("LOCKSTEP_IN")))
LOCKSTEP_OUT = IO.for_fd(Integer(ENV.fetch("LOCKSTEP_OUT")))
LOCKSTEP_OUT.sync = true

def run_benchmark(_num_itrs_hint, **)
  LOCKSTEP_OUT.puts "ready #{RUBY_DESCRIPTION}"
  while (command = LOCKSTEP_IN.getc) == "r"
    compile = RubyVM::ZJIT.stats(:compile_time_ns)
    gcs, gc_ns = GC.count, GC.total_time
    cpu = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID)
    wall = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    yield
    wall = Process.clock_gettime(Process::CLOCK_MONOTONIC) - wall
    cpu = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - cpu
    LOCKSTEP_OUT.puts "#{wall} #{cpu} #{GC.count - gcs} #{GC.total_time - gc_ns} #{RubyVM::ZJIT.stats(:compile_time_ns) - compile}"
  end
end
