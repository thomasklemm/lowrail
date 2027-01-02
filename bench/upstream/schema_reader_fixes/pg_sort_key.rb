# Main's batched readers with current_schemas in the sort key computed once (ONCE=1) or per row, with 1 and 300 schemas on the path. Needs the database pg_cost.rb makes.
require "active_record"; AR = ActiveRecord::Base; AR.establish_connection(adapter: "postgresql", host: ENV["PGHOST"], username: "user", database: "cost_tpg"); c = AR.lease_connection
ActiveRecord::ConnectionAdapters.resolve("postgresql").prepend(Module.new { private def resolved_tables(*) = super.sub("array_position(current_schemas(false), n.nspname)", "array_position((SELECT current_schemas(false)), n.nspname)").tap { |s| raise "no match" unless s.include?("(SELECT current_schemas(false))") } }) if ENV["ONCE"]
now = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
best = ->(k, &b) { 3.times.map { s = now.(); k.times(&b); (now.() - s) / k * 1000 }.min.round(2) }
{ "s7, public" => ["1 schema", 60, 10], (0...300).map { "s#{_1}" }.join(", ") => ["300 schemas", 3, 1] }.each { |p, (l, a, b)| c.schema_search_path = p
  puts "#{l}: " + %i[primary_keys indexes check_constraints].map { |m| "#{m} one #{best.(a) { c.public_send(m, "t9") }} / list #{best.(b) { c.public_send(m, (0...50).map { "t#{_1}" }) }} ms" }.join("; ") }
