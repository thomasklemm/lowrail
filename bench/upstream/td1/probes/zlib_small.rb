# frozen_string_literal: true

# Cost of Zlib::Inflate.inflate on a cache-sized entry (2 KB raw) when other
# threads compete for the GVL: T threads, each alternating ~WORK_US of Ruby
# work with one inflate. Per inflate: wall time including re-acquiring the GVL.
#   ruby zlib_small.rb THREADS [WORK_US]
require "zlib"
threads = Integer(ARGV.fetch(0, "1"))
work_us = Integer(ARGV.fetch(1, "800"))
raw = Marshal.dump(Array.new(60) { |i| { id: i, title: "Story title #{i} about rails", score: i * 3 } })[0, 2048]
z = Zlib::Deflate.deflate(raw)
spin = ->(us) { t = Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond) + us; nil while Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond) < t }
stop = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 3
res = Array.new(threads) do
  Thread.new do
    n = 0; ns = 0
    while Process.clock_gettime(Process::CLOCK_MONOTONIC) < stop
      spin.(work_us)
      t = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
      Zlib::Inflate.inflate(z)
      ns += Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - t
      n += 1
    end
    [n, ns]
  end
end.map(&:value)
n = res.sum(&:first)
printf("%d threads, %d us work: %d inflates, %.3f ms per inflate (wall), %.0f iterations/s total\n", threads, work_us, n, res.sum(&:last) / n / 1e6, n / 3.0)
