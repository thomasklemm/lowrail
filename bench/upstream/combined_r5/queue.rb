# ruby queue.rb WORKERS PHASE:ARMS... : every phase for every app, earlier phases first, never two processes on one app copy.
# ARMS: abba (w o o2 w2) or clean (c c2).
workers, *specs = ARGV
apps = ENV["APPS"]&.split(",") || %w[mastodon casa lobsters fizzy rubygems hackatime writebook campfire pingcrm blog redprints-cfp react-starter-kit]
tasks = specs.flat_map { |s| ph, arms = s.split(":"); apps.map { |a| [ph, a, arms == "abba" ? %w[w o o2 w2] : %w[c c2]] } }
busy, lock = {}, Mutex.new
t0 = Time.now
Array.new(Integer(workers)) { Thread.new {
  loop do
    task = lock.synchronize { i = tasks.index { |_, a, _| !busy[a] }; i && tasks.delete_at(i).tap { busy[_1[1]] = true } }
    if task
      ph, a, arms = task
      arms.each { |arm| r = `bash #{__dir__}/arm.sh #{ph} #{a} #{arm} 2>&1`; lock.synchronize { puts "#{((Time.now - t0) / 60).round(1)} #{r.lines.last}"; $stdout.flush } }
      lock.synchronize { busy.delete(a) }
    elsif lock.synchronize { tasks.empty? } then break
    else sleep 2 end
  end
} }.each(&:join)
puts "QUEUE DONE"
