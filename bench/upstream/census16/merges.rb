# frozen_string_literal: true

# script/upstream-bench cases for single merges in this range: first parent as base, merge as candidate.
require "active_record"
require "active_job"
require "sqlite3"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.create_table(:authors) { |t| t.string :name }
class Author < ActiveRecord::Base
end
Author.create!(name: "A")
connection = Author.lease_connection
adapter = connection.class
symbol_keys = ActiveJob::Arguments.serialize([{ id: 1, action: "a", target: "t", locals: { a: 1 } }])
string_keys = ActiveJob::Arguments.serialize([{ "id" => 1, "action" => "a", "target" => "t", "locals" => { "a" => 1 } }])
integers = ActiveJob::Arguments.serialize([1, 2])

{
  "lease_connection" => -> { Author.lease_connection },
  "with_connection" => -> { Author.with_connection { _1 } },
  "quote_table_name" => -> { adapter.quote_table_name("authors") },
  "quote_column_name" => -> { adapter.quote_column_name("name") },
  "find" => -> { Author.find(1) },
  "where to_sql" => -> { Author.where(name: "A").order(:id).to_sql },
  "deserialize symbol keys" => -> { ActiveJob::Arguments.deserialize(symbol_keys) },
  "deserialize string keys" => -> { ActiveJob::Arguments.deserialize(string_keys) },
  "deserialize integers" => -> { ActiveJob::Arguments.deserialize(integers) },
}.each { |name, call| UpstreamBench.report(name, &call) }
