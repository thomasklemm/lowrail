require_relative "db"; AR.establish_connection(CONF); K = AR.connection
K.create_table(:tp_notes, force: true) { |t| t.integer :doc_id }
K.create_table(:tp_docs, force: true) { |t| t.string :title; t.integer :n, default: 0; t.integer :lock_version, default: 0 if ENV["LOCK"]; t.datetime :updated_at; t.virtual :search, type: :tsvector, as: "to_tsvector('english', coalesce(title, ''))", stored: true }
class Doc < AR; self.table_name = "tp_docs"; has_many :notes; def up_changed = (@u ||= 0); after_update { @u = up_changed + 1 }; end; class Note < AR; self.table_name = "tp_notes"; belongs_to :doc, touch: true; end
T = ->(l, r) { ch = r.changes; lk = begin r.with_lock { :ok }; rescue => e; "#{e.class}: #{e.message[0, 55]}"; end; puts "#{l}: changes=#{ch} with_lock=#{lk}" }
lean = -> { Doc.select(Doc.column_names - ["search"]).find(Doc.create!(title: "alpha").id) }
r = lean.(); r.touch; T.("lean touch", r)
r = lean.(); Note.create!(doc: r); T.("lean belongs_to touch", r)
r = lean.(); AR.transaction { Note.create!(doc: r); Note.create!(doc: r) }; T.("lean belongs_to touch tx", r)
r = lean.(); r.update!(n: 2); T.("lean update", r)
r = Doc.create!(title: "alpha"); Doc.find(r.id).update!(title: "beta"); Note.create!(doc: r) rescue p $!; T.("other process changed title, belongs_to touch", r)
r = Doc.create!(title: "alpha"); r.touch; T.("fresh touch", r)
r = Doc.create!(title: "alpha"); r.title = "zeta"; r.touch; p r.changes; r.save!; puts "dirty title kept: #{r.reload.title} #{r.search}"
