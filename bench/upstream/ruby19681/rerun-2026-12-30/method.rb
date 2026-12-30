# The script behind the PR's 957 ms -> 457 ms figure: one method of N `s ^= o.hash` calls, called three times.
n = Integer(ARGV[0])
src = +"def big(o)\n  s = 0\n"
n.times { src << "  s ^= o.hash\n" }
src << "  s\nend\n"
eval(src)
o = Object.new
clock = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) }
t = clock.()
3.times { big(o) }
first_calls = clock.() - t
500.times { big(o) }
t = clock.()
500.times { big(o) }
warm = clock.() - t
if (s = RubyVM::ZJIT.stats)
  puts "first_3_calls_ns=#{first_calls} warm_call_ns=#{warm / 500} " + %i[compile_time_ns compile_lir_time_ns compiled_iseq_count failed_iseq_count code_region_bytes].map { "#{_1}=#{s[_1]}" }.join(" ")
end
