# frozen_string_literal: true

# Does a short call that releases the GVL make a thread wait for it under
# contention? T threads each run "requests" of about WORK_MS of Ruby work with
# one call in the middle: nothing (control), Zlib.inflate of a 2 KB cache-sized
# entry, a Zlib.deflate of it, or a 200-byte write to a log file. Reports GVL
# wait per request (gvltools) and the call's own time.
#   ruby gvl_release.rb [THREADS] [SECONDS]
$LOAD_PATH.unshift(*Dir[File.expand_path("~/td1gems-#{RUBY_REVISION[0, 10]}/gems/gvltools-*/lib")])
require "gvltools"
require "zlib"
require "logger"
GVLTools::LocalTimer.enable
threads = Integer(ARGV.fetch(0, "5"))
seconds = Float(ARGV.fetch(1, "4"))
payload = Marshal.dump(Array.new(60) { |i| { id: i, title: "Story title #{i} about rails and ruby", score: i * 3 } })
payload = payload[0, 2048]
deflated = Zlib::Deflate.deflate(payload)
log = Logger.new(File.open("/tmp/td1-gvl-probe.log", "a").tap { _1.sync = true })
calls = {
  "none" => -> {},
  "Zlib.inflate 2 KB" => -> { Zlib::Inflate.inflate(deflated) },
  "Zlib.deflate 2 KB" => -> { Zlib::Deflate.deflate(payload) },
  "Logger#info to a file" => -> { log.info("x" * 200) },
}
work = ->(n) { s = 0; n.times { |i| s += i.to_s.size }; s }
n = 1; n *= 2 while (t = Process.clock_gettime(Process::CLOCK_MONOTONIC); work.(n); Process.clock_gettime(Process::CLOCK_MONOTONIC) - t) < 0.001
puts "#{RUBY_DESCRIPTION}; #{threads} threads; #{n} iterations ~1 ms per half request"
calls.each do |name, call|
  stop = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
  results = Array.new(threads) do
    Thread.new do
      reqs = 0; gvl = 0; ct = 0
      while Process.clock_gettime(Process::CLOCK_MONOTONIC) < stop
        g0 = GVLTools::LocalTimer.monotonic_time
        work.(n)
        c0 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
        call.()
        ct += Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - c0
        work.(n)
        gvl += GVLTools::LocalTimer.monotonic_time - g0
        reqs += 1
      end
      [reqs, gvl, ct]
    end
  end.map(&:value)
  reqs = results.sum(&:first)
  printf("%-24s %6d requests  GVL wait %7.3f ms/request  call (wall, incl. re-acquire) %7.3f ms\n", name, reqs,
    results.sum { _1[1] } / reqs / 1e6, results.sum { _1[2] } / reqs / 1e6)
end
