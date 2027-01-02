require "cases/helper"
class DbgTest < ActiveRecord::TestCase
  def st(c, l)
    m = c.instance_variable_get(:@transaction_manager); puts "#{l}: raw=#{!!c.instance_variable_get(:@raw_connection)} stack=#{m.instance_variable_get(:@stack).map { |t| [t.class.name[/\w+$/], t.dirty?, t.materialized?] }} cd=#{m.instance_variable_get(:@committing_dirty).inspect} rest=#{m.restorable?}"
  end
  test "x" do
    c = ActiveRecord::Base.connection_pool.checkout
    c.disconnect!; st(c, "disc"); c.verify!; st(c, "verify"); c.disconnect!; st(c, "disc2")
    orig = c.method(:active?); done = false; main = Thread.current; t = self
    c.define_singleton_method(:active?) do
      r = orig.call
      if !done && Thread.current.equal?(main)
        done = true; Thread.new { c.select_all("SELECT 1") }.join; t.st(c, "in active?, r=#{r.inspect}")
      end
      r
    end
    begin; c.verify!; puts "ok"; rescue => e; puts "RAISED #{e.message[0, 60]}"; st(c, "after raise"); end
  end
end
