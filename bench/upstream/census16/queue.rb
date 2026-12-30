# frozen_string_literal: true

# ruby queue.rb OUT WORKERS READY_FILE PHASE,... APP[=RUBY]...
# Runs run.sh for every phase and app, earlier phases first, never two at once on one app copy. An app waits until
# READY_FILE holds its line "APP exit 0" (written by the setup lanes).
out, workers, ready, phases, *apps = ARGV
rubies = apps.to_h { |a| name, ruby = a.split("="); [name, ruby || "4.1.0"] }
tasks = phases.split(",").product(rubies.keys).reject { |phase, app| phase.include?("zjit") && rubies[app] != "4.1.0" }
busy, lock = {}, Mutex.new
started = Time.now
Array.new(Integer(workers)) do
  Thread.new do
    loop do
      task = lock.synchronize do
        up = File.exist?(ready) ? File.read(ready) : ""
        i = tasks.index { |_, app| !busy[app] && up.match?(/^#{Regexp.escape(app)} exit 0/) }
        i && tasks.delete_at(i).tap { busy[_1[1]] = true }
      end
      if task
        phase, app = task
        t = Time.now
        ok = system("bash", "#{__dir__}/run.sh", out, rubies[app], app, phase, out: "/tmp/c16-#{app}-#{phase}.log", err: %i[child out])
        lock.synchronize { busy.delete(app); puts "#{((Time.now - started) / 60).round} min: #{app} #{phase} #{ok ? "done" : "FAILED"} in #{(Time.now - t).round}s"; $stdout.flush }
      elsif lock.synchronize { tasks.empty? }
        break
      else
        sleep 5
      end
    end
  end
end.each(&:join)
puts "QUEUE DONE"
