# frozen_string_literal: true

require "active_record"
require "json"

class Post < ActiveRecord::Base
  has_many :comments
end

class Comment < ActiveRecord::Base
  belongs_to :post
end

adapter, shape = ARGV
ActiveRecord::Base.establish_connection(adapter: adapter, database: adapter == "sqlite3" ? ":memory:" : "acp")
db = ActiveRecord::Base.lease_connection
db.create_table(:posts, temporary: true) { |t| t.string :title; t.integer :state }
db.create_table(:comments, temporary: true) { |t| t.integer :post_id }
2.times { Post.create!(title: "a", state: 1).comments.create! }
queries = {
  find: -> { Post.find(1) },
  where: -> { Post.where(title: "a", state: 1).load },
  join: -> { Post.joins(:comments).where(comments: { id: 1 }).load },
  preload: -> { Post.preload(:comments).where(state: 1).load }
}

C = Arel::Collectors
raise unless C::Composite.new(nil, nil).instance_variable_defined?(:@preparable) == (shape == "single")

module Spies
  %w[plain_string sql_string bind composite].each do |name|
    path = $LOADED_FEATURES.find { _1.end_with?("/arel/collectors/#{name}.rb") }
    module_eval File.read(path), path
  end
end
visitor = db.visitor
bind_block = visitor.send(:bind_block)
cases = {}
receipts = {}
queries.each do |name, query|
  nodes = []
  visitor.define_singleton_method(:compile) do |node, collector|
    raise unless collector.is_a?(C::Composite)
    nodes << [node, collector.preparable == true]
    super(node, collector)
  end
  query.call
  count = nodes.size
  query.call
  visitor.singleton_class.remove_method(:compile)
  raise unless nodes.size == (name == :find ? 1 : 2 * count)
  receipts[name] = { cold: count, warm: nodes.size - count }
  nodes.take(count).each_with_index do |(node, prepared), i|
    key = "#{name}#{i}"
    parts = []
    source = { compile: [], replay: [], buffers: [] }
    start = ["c = C::Composite.new(C::SQLString.new, C::Bind.new)", "c.retryable = true"]
    start << "c.preparable = true" if prepared
    source[:compile] = start + ["visitor.compile(node, c)"]
    source[:replay] = start.dup
    source[:buffers] << 'sql = +""; binds = []'
    counts = Hash.new(0)
    sql = Spies::Arel::Collectors::SQLString.new
    binds = Spies::Arel::Collectors::Bind.new
    collector = Spies::Arel::Collectors::Composite.new(sql, binds)
    arg = ->(value) { parts << value; "parts[#{parts.size - 1}]" }
    visiting = false
    [collector, sql, binds].each do |receiver|
      %i[<< add_bind add_binds value retryable= preparable=].each do |method|
        next unless receiver.respond_to?(method)
        receiver.define_singleton_method(method) do |*args, &block|
          counts["#{self.class.name.split('::').last}##{method}"] += 1
          if equal?(collector)
            case method
            when :<< then source[:replay] << "c << #{arg.call(args.first)}"
            when :preparable=, :retryable= then source[:replay] << "c.#{method} #{arg.call(args.first)}" if visiting
            when :add_bind, :add_binds
              source[:replay] << "c.#{method}(#{args.map(&arg).join(', ')}, &bind_block)"
            end
          elsif equal?(sql) && method == :<<
            source[:buffers] << "sql << #{arg.call(args.first)}"
          elsif equal?(binds) && method == :add_bind
            source[:buffers] << "binds << #{arg.call(args.first)}"
          elsif equal?(binds) && method == :add_binds
            values = arg.call(args.first)
            values += ".map(&#{arg.call(args.last)})" if args[1]
            source[:buffers] << "binds.concat(#{values})"
          end
          super(*args, &block)
        end
      end
    end
    collector.retryable = true
    collector.preparable = true if prepared
    visiting = true
    expected = visitor.compile(node, collector)
    source[:replay] << "c.value"
    source[:buffers] << "[sql, binds]"
    receipts[key] = { sql: expected.first, binds: expected.last.size, prepared: prepared, calls: counts }
    source.each do |kind, lines|
      run = eval("-> { #{lines.join("\n")} }", binding)
      raise "#{key} #{kind}" unless run.call == expected
      cases["#{key}/#{kind}"] = run
    end
  end
end
warmup = Integer(ENV.fetch("ACP_WARMUP", "3000"))
n = Integer(ENV.fetch("ACP_N", "500"))
puts JSON.generate(ruby: RUBY_DESCRIPTION, adapter: adapter, shape: shape, queries: receipts, warmup: warmup, n: n)
exit unless ENV["CENSUS_CPU_EXT"]
require ENV.fetch("CENSUS_CPU_EXT")

def counters
  if RubyVM::YJIT.enabled?
    RubyVM::YJIT.runtime_stats.slice(:compiled_iseq_count, :compiled_block_count, :invalidation_count)
  elsif RubyVM::ZJIT.enabled?
    RubyVM::ZJIT.stats.slice(:compiled_iseq_count, :failed_iseq_count, :compiled_side_exit_count, :invalidation_count, :invalidation_time_ns)
  else
    {}
  end
end

cases["empty"] = -> {}
mix = cases.select { |key, _| key.end_with?("/replay") }.values
cases["mix"] = -> { mix.each(&:call) }
measure = ->(run, interval) { CensusCpu.measure(41231, interval) { n.times { run.call } } }
warmup.times { cases.each_value(&:call) }
# Otherwise the harness itself crosses the JIT threshold in the preload windows.
100.times { counters; measure.call(cases.fetch("empty"), 0) }
if RubyVM::YJIT.enabled?
  raise "collector not compiled" if RubyVM::YJIT.insns_compiled(C::Composite.instance_method(:<<)).empty?
end
cases.each do |key, run|
  GC.start
  GC.disable
  2.times { measure.call(run, 0) }
  before = counters
  window = measure.call(run, 1 << 29)
  after = counters
  GC.enable
  puts JSON.generate(key: key, ir: window.fetch(:work_ir).fdiv(n), before: before, after: after)
end
