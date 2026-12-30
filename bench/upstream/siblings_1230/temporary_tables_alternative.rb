# The TPG1 reviewer's replacement for resolved_tables and the dumper override, loaded over head 32d8d50176.
require 'active_record'
require 'active_record/connection_adapters/postgresql_adapter'
module ActiveRecord::ConnectionAdapters::PostgreSQL::SchemaStatements
  private
  def resolved_tables(tables)
    schema, = extract_schema_qualified_name(tables.first)
    scope = case schema
    when nil
      "pg_table_is_visible(oid)"
    when "pg_temp"
      "relnamespace = pg_my_temp_schema()"
    else
      "relnamespace = (SELECT oid FROM pg_namespace WHERE nspname = #{quote(schema)})"
    end
    <<~SQL.chomp
      WITH tables AS (
        SELECT oid, relname, relkind, relpersistence
        FROM pg_class
        WHERE relname IN (#{quoted_table_names(tables)}) AND #{scope}
      )
    SQL
  end
end
class ActiveRecord::ConnectionAdapters::PostgreSQL::SchemaDumper
  private
  def read_schema_metadata(tables)
    names = tables.index_by { |table| ActiveRecord::ConnectionAdapters::PostgreSQL::Name.new(schema_name, table).quoted }
    super(names.keys)
    [@columns, @table_options, @primary_keys, @indexes, @foreign_keys, @check_constraints,
      @exclusion_constraints, @unique_constraints].compact.each { |rows| rows.transform_keys!(names) }
    @foreign_keys&.each { |table, keys| keys.each { |key| key.from_table = table } }
  end
end
