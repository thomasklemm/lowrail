require "active_support/all"

Time.zone = "Eastern Time (US & Canada)"
utc = Time.utc(2026, 12, 15, 10, 30, 15, 123_456)
zoned = Time.zone.local(2026, 12, 15, 10, 30, 15.5)
in_utc = utc.in_time_zone("UTC")
days = 30.days

UpstreamBench.report("utc_time.advance(days: -30)") { utc.advance(days: -30) }
UpstreamBench.report("30.days.ago(zoned)") { days.ago(zoned) }
UpstreamBench.report("30.days.ago(utc zone)") { days.ago(in_utc) }
UpstreamBench.report("zoned.beginning_of_week") { zoned.beginning_of_week }
UpstreamBench.report("utc_time.advance(months: -1)") { utc.advance(months: -1) }
UpstreamBench.report("zoned.advance(hours: 5)") { zoned.advance(hours: 5) }
offset = Time.new(2026, 12, 15, 10, 30, 15, "-05:00")
UpstreamBench.report("offset_time.advance(days: -1)") { offset.advance(days: -1) }
