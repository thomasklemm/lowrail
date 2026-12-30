require "json"
require_relative "../../../script/measurement_env"
MeasurementEnv.isolate!

base, head, db, jit = ARGV
ENV.update("TARGET_DB" => db, "RAILS_ENV" => "test")
random = Random.new(83)
workers = [base, base, head].map do |dir|
  gemfile = File.expand_path("gemfiles/rails_8_1.gemfile", dir)
  IO.popen({"BUNDLE_GEMFILE" => gemfile}, [RbConfig.ruby, "--#{jit}", File.join(__dir__, "ssq1_wall.rb")], "r+", chdir: dir)
end
4.times do
  meta = workers.map { |w| JSON.parse(w.readline) }
  puts meta.to_json
  30.times do
    row = []
    [0, 1, 2].shuffle(random: random).each do |i|
      workers[i].puts "run"
      row[i] = JSON.parse(workers[i].readline)
    end
    puts row.to_json
  end
  workers.each { |w| w.puts "next" }
end
workers.each { |w| w.close; abort unless $?.success? }
