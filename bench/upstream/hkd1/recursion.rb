# One thread, no subclass: a hook that calls attribute before super, without a guard.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :name } }
class User < ActiveRecord::Base
  def self.load_schema! = (attribute :nick, :string; super)
end
puts((User.new(nick: "n").attributes.inspect rescue "#{$!.class}: #{$!.message[0, 60]}"))
