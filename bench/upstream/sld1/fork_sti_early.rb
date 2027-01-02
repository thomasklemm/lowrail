# A process forks while another thread is loading User. The child process then uses Admin < User. Checks open PR 59643 with a shared monitor.
require "active_support/all"; require "active_record"; require "tmpdir"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "#{Dir.mktmpdir}/f.sqlite3"); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.lease_connection.create_table(:users) { |t| t.string :type; t.string :name }
$stdout.sync = true
ENTERED, RELEASE = Queue.new, Queue.new
$pause = true
class User < ActiveRecord::Base
  singleton_class.attr_accessor :hooks
  def self.load_schema! = (self.hooks = hooks.to_i + 1; super)
end
module PauseBeforePublishing
  def load_schema!
    if model_class.equal?(User) && $pause
      $pause = false; ENTERED << 1; RELEASE.pop
    end
    super
  end
end
ActiveRecord::ModelSchema::SchemaContext.prepend(PauseBeforePublishing)
class Admin < User; end
t = Thread.new { User.load_schema }
ENTERED.pop
pid = fork do
  %i[Admin User].permutation.each do |first, second|
    pid2 = fork do
      r = Thread.new { [first, second].each { Object.const_get(_1).new(name: "x") }; "User loaded: #{!!User.loaded_mapped_table}, User hooks: #{User.hooks.to_i}, Admin hooks: #{Admin.hooks.to_i}" rescue "#{$!.class}: #{$!.message[0, 120]}" }
      puts "  #{first} first: #{r.join(5) ? r.value : "stuck"}"; exit!(0)
    end
    Process.wait(pid2)
  end
  exit!(0)
end
Process.wait(pid); RELEASE << 1; t.join
