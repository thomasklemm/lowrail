# K=caller|bt|raise|to_s, D=frames of recursion, N=calls. GC is off; Ir per call = (Ir(N=300) - Ir(N=100)) / 200.
GC.disable
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
n = ENV.fetch("N").to_i
k = ENV.fetch("K")
locations = deep(ENV.fetch("D").to_i) { caller_locations }
deep(ENV.fetch("D").to_i) do
  if ENV["SHOW"]
    puts "frames=#{caller.size} path_bytes=#{__FILE__.bytesize} line=#{caller[1].inspect} line_bytes=#{caller[1].bytesize}"
    exit
  end
  case k
  when "caller" then n.times { caller }
  when "bt" then n.times { begin; raise "x"; rescue => e; e.backtrace; end }
  when "to_s" then n.times { locations.each(&:to_s) }
  when "raise" then n.times { begin; raise "x"; rescue => e; end }
  end
end
