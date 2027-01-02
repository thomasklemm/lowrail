require "cases/helper"
class DetATest < ActiveRecord::TestCase
  test "verify! while another thread reconnects" do
    c = ActiveRecord::Base.connection_pool.checkout
    p pinned: c.equal?(ActiveRecord::Base.lease_connection), open: c.transaction_open?
    c.disconnect! ; p after_disconnect_open: c.transaction_open?
    c.verify!; p after_verify_open: c.transaction_open?
    c.disconnect!
    orig = c.method(:active?); done = false; main = Thread.current
    c.define_singleton_method(:active?) do
      r = orig.call
      if !done && Thread.current.equal?(main)
        done = true
        Thread.new { c.begin_transaction if ENV["BEGIN_TX"]; c.select_all("SELECT 1") }.join(1)
      end
      r
    end
    c.verify!
    assert c.active?
  ensure
    c&.singleton_class&.send(:remove_method, :active?)
  end
end
