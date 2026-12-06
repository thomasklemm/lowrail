require "test/unit"
class TN1ExtraTest < Test::Unit::TestCase
  def test_negative_offset_all
    assert_equal(Time.utc(2026, 3, 4, 4), Time.new(2026, 2, 31, 23, 0, 0, -18000))
    assert_equal(Time.utc(2026, 3, 4, 4), Time.new(2026, 2, 31, 23, 0, 0, "-05:00"))
    assert_equal(Time.utc(2024, 3, 3, 4), Time.new(2024, 2, 31, 23, 0, 0, "-05:00"))
    assert_equal(Time.utc(2000, 3, 3, 4), Time.new(2000, 2, 31, 23, 0, 0, "-05:00"))
    assert_equal(Time.utc(1900, 3, 4, 4), Time.new(1900, 2, 31, 23, 0, 0, "-05:00"))
    assert_equal(Time.utc(2026, 5, 2, 4), Time.new(2026, 4, 31, 23, 0, 0, "-05:00"))
    assert_equal(Time.utc(2026, 5, 2, 5), Time.new(2026, 4, 31, 24, 0, 0, "-05:00"))
    assert_equal(Time.utc(2026, 3, 4, 4), Time.new("2026-02-31 23:00:00 -05:00"))
  end
  def test_local_month_mday_normalization
    assert_equal(Time.local(3_000_000_000, 3, 2, 23), Time.new(3_000_000_000, 2, 31, 23))
  end
  def test_auckland_local_and_new
    ENV["TZ"] = "Pacific/Auckland"
    assert_equal("2000-10-01 03:30:00 +1300", Time.local(2000, 9, 31, 3, 30).to_s)
    assert_equal("2000-10-01 03:30:00 +1300", Time.new(2000, 9, 31, 3, 30).to_s)
  ensure
    ENV.delete("TZ")
  end
end
