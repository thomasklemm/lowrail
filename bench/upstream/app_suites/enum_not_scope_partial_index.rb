# A negative enum scope on a NOT NULL column: can PostgreSQL still use the partial index declared for it, and which rows
# does the scope return through a left join?
# RAILS=path/to/rails [PGHOST PGPORT PGUSER] ruby enum_not_scope_partial_index.rb
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "pg" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "postgres")
C = ActiveRecord::Base.lease_connection
C.execute "CREATE TEMP TABLE customers (id bigserial PRIMARY KEY)"
C.execute "CREATE TEMP TABLE invoices (id bigserial PRIMARY KEY, customer_id bigint, payment_status integer NOT NULL, due_on date)"
C.execute "INSERT INTO customers SELECT FROM generate_series(1, 3)"
C.execute "INSERT INTO invoices (customer_id, payment_status, due_on) SELECT 1, CASE WHEN i % 1000 = 0 THEN 0 ELSE 1 END, date '2026-01-01' + i % 300 FROM generate_series(1, 300000) i"
C.execute "CREATE INDEX unpaid ON invoices (due_on) WHERE payment_status <> 1"
C.execute "ANALYZE invoices"
class Invoice < ActiveRecord::Base; enum :payment_status, { pending: 0, succeeded: 1 }; end
class Customer < ActiveRecord::Base; has_many :invoices; end
puts ActiveRecord.version
scope = Invoice.not_succeeded.where(due_on: ...Date.new(2026, 2, 1)).order(:due_on).limit(100)
puts scope.to_sql
[false, true].each do |prepared|
  plan = prepared ? scope.explain.inspect : C.select_values("EXPLAIN #{scope.to_sql}").join("\n")
  puts "#{prepared ? "explain" : "literal"}: uses the partial index #{plan.include?("unpaid")}; #{plan[/(Index Scan|Seq Scan|Bitmap Heap Scan|Parallel Seq Scan).*/]}"
end
puts "rows #{scope.unscope(:limit).count}, customers through a left join #{Customer.left_joins(:invoices).merge(Invoice.not_succeeded).distinct.count}"
