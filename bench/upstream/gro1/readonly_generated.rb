require_relative "db"; AR.establish_connection(CONF); K = AR.connection
K.create_table(:rg_recs, force: true) { |t| t.string :first; t.string :last; t.integer :lock_version, default: 0 if ENV["LOCK"]; t.datetime :updated_at; t.virtual :full, type: :string, as: "first || ' ' || last", stored: true }
[true, false].each do |raise_on|
  ActiveRecord.raise_on_assign_to_attr_readonly = raise_on
  Object.send(:remove_const, :Rec) if defined?(Rec); Rec = Class.new(AR) { self.table_name = "rg_recs"; include ActiveRecord::AttributeMethods; attr_readonly :full }
  { create: -> { Rec.create!(first: "a", last: "b").full }, update: -> { r = Rec.create!(first: "a", last: "b"); r.update!(first: "z"); [r.full, r.saved_changes.keys] }, touch: -> { Rec.create!(first: "a", last: "b").touch }, assign: -> { r = Rec.create!(first: "a", last: "b"); r.full = "x" } }.each do |n, f|
    v = begin f.call.inspect; rescue => e; "!! #{e.class}: #{e.message}"; end; puts "raise=#{raise_on} #{n}: #{v} row=#{K.select_rows("SELECT first, \"full\" FROM rg_recs ORDER BY id DESC LIMIT 1").inspect}"
  end
end
