# every spring-forward gap 1970-2037 in every zone: local times at its start, middle (with a fraction) and last second,
# and one hour either side, built from a Time and a DateTime
$:.unshift "#{ENV.fetch("RAILS")}/activesupport/lib"
require "active_support"; require "active_support/all"
n = bad = differ = 0
TZInfo::Timezone.all_identifiers.each do |id|
  zone = ActiveSupport::TimeZone[id] or next
  zone.tzinfo.transitions_up_to(Time.utc(2038), Time.utc(1970)).each do |t|
    gap = t.offset.observed_utc_offset - t.previous_offset.observed_utc_offset
    next unless gap > 0
    s = t.at.to_i + t.previous_offset.observed_utc_offset
    [s, s + gap / 2 + 0.25r, s + gap - 1, s - 3600, s + gap + 3600].each_with_index do |l, i|
      time = Time.at(l).utc; dt = DateTime.new(time.year, time.month, time.day, time.hour, time.min, time.sec + time.subsec)
      a = ActiveSupport::TimeWithZone.new(nil, zone, time); b = ActiveSupport::TimeWithZone.new(nil, zone, dt)
      n += 1; differ += 1 unless a == b && a.to_s == b.to_s && b.time.is_a?(DateTime)
      want = i < 3 ? l + gap : l
      bad += 1 unless b.time.to_time.utc.to_r == want
    end
  end
end
puts "#{ActiveSupport.version}: #{n} local times; DateTime differs from Time #{differ}; DateTime not moved by exactly the gap #{bad}"
