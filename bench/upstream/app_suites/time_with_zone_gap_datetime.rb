# A time zone's wall clock skips an hour when daylight saving time starts. What does a TimeWithZone made from a DateTime
# return when it lands in that gap? RAILS=path/to/rails ruby time_with_zone_gap_datetime.rb
$:.unshift "#{ENV.fetch("RAILS")}/activesupport/lib"
require "active_support"; require "active_support/all"
puts ActiveSupport.version
at = ->(klass, y, m, d, h, min, zone) { (klass == Time ? Time.utc(y, m, d, h, min) : DateTime.civil(y, m, d, h, min)).in_time_zone(zone) }
{ "beginning_of_day (Santiago, 6 Sep)" => ->(k) { at[k, 2026, 9, 6, 12, 0, "America/Santiago"].beginning_of_day },
  "+ 1.day (Berlin, 28 Mar 02:30)" => ->(k) { at[k, 2026, 3, 28, 1, 30, "Europe/Berlin"] + 1.day },
  "change(hour: 2) (Berlin, 29 Mar)" => ->(k) { at[k, 2026, 3, 29, 12, 0, "Europe/Berlin"].change(hour: 2) },
  "+ 1.day, 30 minute gap (Lord Howe, 3 Oct 02:15)" => ->(k) { at[k, 2026, 10, 2, 15, 45, "Australia/Lord_Howe"] + 1.day },
  "+ 1.day, no gap (Berlin, 1 May)" => ->(k) { at[k, 2026, 5, 1, 1, 30, "Europe/Berlin"] + 1.day },
  "TimeWithZone.new(nil, zone, local) (Santiago)" => ->(k) { ActiveSupport::TimeWithZone.new(nil, ActiveSupport::TimeZone["America/Santiago"], k == Time ? Time.utc(2026, 9, 6) : DateTime.civil(2026, 9, 6)) },
}.each { |name, call| puts "#{name}: from a Time #{call[Time]}, from a DateTime #{call[DateTime]}" }
