# uploads request.body through Puma: run from TREE/activestorage with -Ilib:test
require "test_helper"; require "database/setup"; require "puma"; require "puma/server"; require "net/http"
Minitest.singleton_class.define_method(:autorun) {}; $stdout.sync = true; at_exit { exit!(0) }
ActiveRecord::Base.connection_pool.pin_connection!(true)
app = lambda do |env|
  io = ActionDispatch::Request.new(env).body
  data = "#{io.class} path_exists=#{io.respond_to?(:path) && io.path ? File.exist?(io.path) : nil}"
  r = begin; b = ActiveStorage::Blob.create_and_upload!(io: io, filename: "a.bin"); "stored #{b.download.bytesize} bytes"; rescue => e; e.class.to_s; end
  [200, {}, ["#{data} -> #{r}"]]
end
s = Puma::Server.new(app, nil, log_writer: Puma::LogWriter.null, min_threads: 1, max_threads: 1); port = s.add_tcp_listener("127.0.0.1", 0).addr[1]; s.run
[1_000, 200_000].each { |n| puts "#{n}: #{Net::HTTP.post(URI("http://127.0.0.1:#{port}/"), "x" * n).body}" }
