require File.expand_path("test/dummy/config/environment")
require "socket"

abort unless Rails.env.test? && SolidQueue::Record.connection_db_config.database == "test_queue"

class Plain < ActiveJob::Base; end
ActiveRecord::Base.logger = ActiveJob::Base.logger = nil
STDOUT.sync = true

def counters
  if RubyVM::YJIT.enabled?
    RubyVM::YJIT.runtime_stats.fetch_values(:compiled_iseq_count, :compiled_block_count, :invalidation_count)
  else
    RubyVM::ZJIT.stats.fetch_values(:compiled_iseq_count, :compiled_side_exit_count, :failed_iseq_count, :invalidation_time_ns)
  end
end

def enqueue(kind)
  kind == "due" ? Plain.perform_later : Plain.set(wait: 1.hour).perform_later
end

def window(kind, n)
  GC.start
  GC.disable
  before = counters
  start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  n.times { enqueue(kind) }
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
  [elapsed * 1e6 / n, before, counters]
ensure
  GC.enable
end

record = SolidQueue::Record
config = record.connection_db_config.configuration_hash
server = TCPServer.new("127.0.0.1", 0)
Thread.new do
  loop do
    client = server.accept
    db = TCPSocket.new("127.0.0.1", config.fetch(:port))
    [client, db].each { |socket| socket.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_NODELAY, 1) }
    [[client, db, 0], [db, client, 0.0005]].each do |src, dst, delay|
      Thread.new(src, dst, delay) do |input, output, wait|
        loop do
          bytes = input.readpartial(65_536)
          sleep(wait) if wait > 0
          output.write(bytes)
        end
      rescue EOFError, IOError, SystemCallError
        output.close
      end
    end
  end
end

%w[local delayed].each do |mode|
  record.establish_connection(config.merge(port: server.addr[1])) if mode == "delayed"
  %w[due scheduled].each do |kind|
    (mode == "local" ? 5000 : 20).times { enqueue(kind) }
    sql = []
    collect = ->(event) { sql << event.payload[:sql].split.first.upcase }
    ActiveSupport::Notifications.subscribed(collect, "sql.active_record") { enqueue(kind) }
    n = mode == "local" ? 60 : 10
    45.times { window(kind, 2) }
    3.times { window(kind, n) }
    puts [mode, kind, sql, n].to_json
    while STDIN.gets&.chomp == "run"
      puts window(kind, n).to_json
    end
    SolidQueue::Job.delete_all
  end
end
