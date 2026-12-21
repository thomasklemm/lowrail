# frozen_string_literal: true

require "active_record"
require "objspace"

ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "activerecord_unittest")
c = ActiveRecord::Base.lease_connection
c.execute("CREATE TEMP TABLE pgk1 (id serial PRIMARY KEY)")
{
  exec_query: -> { c.exec_query("SELECT 1") },
  select_all: -> { c.select_all("SELECT 1") },
  insert: -> { c.insert("INSERT INTO pgk1 DEFAULT VALUES", returning: "id") },
  cached: -> { c.select_all("SELECT 1") }
}.each do |name, call|
  c.enable_query_cache! if name == :cached
  10.times { call.call }
  GC.start
  GC.disable
  ObjectSpace.trace_object_allocations_clear
  ObjectSpace.trace_object_allocations { call.call }
  ObjectSpace.each_object(Hash) do |hash|
    path = ObjectSpace.allocation_sourcefile(hash)
    next unless path&.include?("connection_adapters/")
    p [name, File.basename(path), ObjectSpace.allocation_sourceline(hash), hash.keys]
  end
  GC.enable
end
