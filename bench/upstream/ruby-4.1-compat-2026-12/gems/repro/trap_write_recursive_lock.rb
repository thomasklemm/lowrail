# A signal trap that writes to STDOUT, delivered right after the main thread's
# `puts` has written its line (as puma's test_shutdown_drains_output does).
#   usage: ruby trap_write_recursive_lock.rb [RUNS]
runs = (ARGV[0] || 50).to_i
script = "STDOUT.sync = true; Signal.trap('TERM') { STDOUT.write('x' * 262144); exit }; puts 'ready'; sleep 60"
fails = 0
runs.times do
  io = IO.popen([RbConfig.ruby, "-e", script, err: [:child, :out]])
  io.gets
  Process.kill(:TERM, io.pid)
  out = io.read
  io.close
  fails += 1 unless $?.success?
  $stderr.puts out[/^.*ThreadError.*$/] if out.include?("ThreadError") && fails == 1
end
puts "#{RUBY_DESCRIPTION[0, 60]}: #{fails}/#{runs} failed"
