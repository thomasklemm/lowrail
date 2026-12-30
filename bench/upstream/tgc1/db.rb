# DB=pg DBNAME=name; the scripts drop and create their own tables
require "active_record"
AR = ActiveRecord::Base
CONF = { adapter: "postgresql", database: ENV.fetch("DBNAME", "hunt") }
