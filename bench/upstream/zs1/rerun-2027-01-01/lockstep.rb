# Wall-time cohort for differences that separate ruby-bench processes can't resolve.
#   ruby lockstep.rb OUT_DIR BENCH CPU FIRST_ROUND LAST_ROUND
# A round boots one process per build (master, aa, head) pinned to the same CPU. The three take turns: each runs one
# iteration while the other two wait, in the six orders in turn, from the first warmup iteration on. Machine speed
# changes that last longer than a few seconds therefore hit all three. Address randomisation stays on, so rounds
# also sample memory layouts. Every iteration is recorded: [wall s, CPU s, GCs, GC ns, compile ns].
# ~/w/rb-ARM is a copy of ~/w/rb per build.
require "json"
require "fileutils"
out, bench, cpu, first, last = ARGV
warm, timed = Integer(ENV.fetch("WARM", 25)), Integer(ENV.fetch("TIMED", 36))
arms = %w[master aa head]
orders = arms.permutation.to_a
FileUtils.mkdir_p(out)
(Integer(first)..Integer(last)).each do |round|
  path = "#{out}/#{bench}-#{round}.json"
  next if File.exist?(path)
  procs = arms.to_h do |arm|
    child_in, to_child = IO.pipe
    from_child, child_out = IO.pipe
    prefix, tree = "#{Dir.home}/rb/#{arm}", "#{Dir.home}/w/rb-#{arm}"
    env = {"HARNESS" => "lockstep", "LOCKSTEP_IN" => child_in.fileno.to_s, "LOCKSTEP_OUT" => child_out.fileno.to_s,
           "PATH" => "#{prefix}/bin:#{ENV["PATH"]}", "RUBYOPT" => nil, "RESULT_JSON_PATH" => "/dev/null"}
    pid = spawn(env, "taskset", "-c", cpu, "#{prefix}/bin/ruby", "--zjit", "benchmarks/#{bench}/benchmark.rb", chdir: tree,
      child_in => child_in, child_out => child_out, [:out, :err] => "#{out}/#{bench}-#{round}-#{arm}.log")
    child_in.close
    child_out.close
    ready = from_child.gets or abort "#{bench} #{arm} did not start, see its log"
    [arm, {pid:, to_child:, from_child:, ruby: ready.delete_prefix("ready ").chomp, rows: []}]
  end
  (warm + timed).times do |i|
    orders[(round + i) % 6].each do |arm|
      p = procs[arm]
      p[:to_child].write("r")
      line = p[:from_child].gets or abort "#{bench} #{arm} died, see its log"
      p[:rows] << line.split.each_with_index.map { |v, j| j < 2 ? v.to_f : v.to_i }
    end
  end
  procs.each_value { _1[:to_child].write("q"); _1[:to_child].close; Process.wait(_1[:pid]) }
  File.write(path, JSON.generate(bench:, round:, warm:, ruby: procs.transform_values { _1[:ruby] }, rows: procs.transform_values { _1[:rows] }))
  puts "#{Time.now.utc.strftime("%FT%TZ")} #{bench} round #{round} done, load #{File.read("/proc/loadavg").split.first(3).join(" ")}"
  $stdout.flush
end
