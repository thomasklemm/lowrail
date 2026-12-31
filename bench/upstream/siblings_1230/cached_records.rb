# Records from Marshal after a column was added. FMT is the format version; set it to 7.1 on both versions to compare.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Marshalling.format_version = Float(ENV["FMT"]) if ENV["FMT"]
DB = ActiveRecord::Base.connection
DB.create_table(:users) { |t| t.string :name; t.integer :age }
class User < ActiveRecord::Base; end
User.create!(name: "Ann", age: 3)
def t(l) = puts("#{l}: " + begin yield.inspect.gsub(/0x\h+/, "0x"); rescue => e; "#{e.class} #{e.message[0, 80]}"; end)
puts "format #{ActiveRecord::Marshalling.format_version}"
s = Marshal.dump(User.first); p1 = User.select(:id, :name).first
t("partial round trip") { Marshal.load(Marshal.dump(p1)).attributes }
t("partial round trip age") { Marshal.load(Marshal.dump(p1)).age }
DB.add_column(:users, :role, :string); User.reset_column_information; User.new
t("cached attributes") { Marshal.load(s).attributes }
t("cached role") { Marshal.load(s).role }; t("cached []") { Marshal.load(s)[:role] }; t("cached role=") { r = Marshal.load(s); r.role = "x"; r.role }
t("cached role_was") { Marshal.load(s).role_was }; t("cached dup") { Marshal.load(s).dup.role }
