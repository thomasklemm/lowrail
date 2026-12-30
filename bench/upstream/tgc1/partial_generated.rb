require_relative "db"; AR.establish_connection(CONF); K = AR.connection
K.create_table(:pg_docs, force: true) { |t| t.string :title; t.string :body; t.integer :n, default: 0; t.integer :lock_version, default: 0 if ENV["LOCK"]; t.datetime :updated_at; t.virtual :search, type: :tsvector, as: "to_tsvector('english', coalesce(title, '') || ' ' || coalesce(body, ''))", stored: true }
class Doc < AR; self.table_name = "pg_docs"; end
class Lean < AR; self.table_name = "pg_docs"; default_scope { select(column_names - ["search"]) }; end
class Ign < AR; self.table_name = "pg_docs"; self.ignored_columns = ["search"]; end
cols = [:id, :title, :n, :updated_at] + (ENV["LOCK"] ? [:lock_version] : [])
T = ->(l, &b) { id = Doc.create!(title: "alpha", body: "b").id; v = begin b.(id).inspect; rescue => e; "!! #{e.class}: #{e.message.lines.first.strip[0, 90]}"; end; puts "#{l}: #{v} row=#{K.select_rows("SELECT title, n, search FROM pg_docs WHERE id = #{id}").inspect}" }
T.("select, update") { |i| r = Doc.select(cols).find(i); r.update(title: "beta"); r.attributes.keys }
T.("select, update other") { |i| Doc.select(cols).find(i).update(n: 3) }
T.("select, touch") { |i| Doc.select(cols).find(i).touch }
T.("select, increment!") { |i| Doc.select(cols).find(i).increment!(:n).n }
T.("select, update_columns") { |i| Doc.select(cols).find(i).update_columns(n: 4) }
T.("select, destroy") { |i| Doc.select(cols).find(i).destroy.destroyed? }
T.("lean default_scope, update") { |i| Lean.find(i).update(title: "beta") }
T.("lean, create") { |i| Lean.create!(title: "q").persisted? }
T.("ignored, update") { |i| Ign.find(i).update(title: "beta") }
T.("full, update") { |i| r = Doc.find(i); r.update(title: "beta"); r.search }
