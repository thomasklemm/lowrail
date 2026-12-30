# A gem that requires one Arel file after active_record, as clickhouse-activerecord 1.7.2 does. RAILS=path/to/rails
%w[activesupport activemodel activerecord].each { $:.unshift "#{ENV.fetch("RAILS")}/#{_1}/lib" }
require "active_record"
begin
  require ARGV[0] || "arel/visitors/to_sql"
  puts "#{ActiveRecord.version}: ok"
rescue NameError => e
  puts "#{ActiveRecord.version}: #{e.message.lines.first.chomp}"
end
