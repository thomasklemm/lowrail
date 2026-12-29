# Time.iso8601 with second 60 in UTC: Ruby 4.1.0 (time 0.5.0) keeps sec 60 on a Time whose instant is the next minute.
# 4.0.10 (time 0.4.2) rolls the fields over, as every Ruby does for offsets other than UTC, Time.utc and Time.parse.
require "time"
t = Time.iso8601("2026-10-31T23:59:60Z")
puts RUBY_DESCRIPTION
p iso8601: t.iso8601, sec: t.sec, equal_to_next_minute: t == Time.utc(2026, 11, 1), offset: Time.iso8601("2026-10-31T23:59:60+02:00").iso8601,
  time_new: Time.new("2026-10-31T23:59:60Z").iso8601, time_utc: Time.utc(2026, 10, 31, 23, 59, 60).iso8601, round_trip: Time.at(t).utc.iso8601
abort "sec 60 kept: #{t.iso8601}" if t.sec == 60
puts "ok"
