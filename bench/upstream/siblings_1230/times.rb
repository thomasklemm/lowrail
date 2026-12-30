# Time arithmetic around clock changes with Time, DateTime and TimeWithZone. Prints one line per call.
require "active_support/all"
ENV["TZ"] = "Europe/Berlin"
ActiveSupport.to_time_preserves_timezone = :zone if ActiveSupport.respond_to?(:to_time_preserves_timezone=) && ActiveSupport::VERSION::MAJOR == 8 && ActiveSupport::VERSION::MINOR < 1 rescue nil
zones = %w[America/New_York Europe/Dublin Australia/Lord_Howe America/Santiago UTC Asia/Kathmandu Pacific/Apia]
locals = [[2026, 3, 8, 1, 59, 59], [2026, 3, 8, 2, 30, 0], [2026, 11, 1, 1, 30, 0], [2026, 3, 29, 1, 30, 0], [2026, 10, 25, 1, 30, 0], [2026, 10, 4, 2, 15, 0], [2026, 4, 5, 1, 45, 0], [2026, 9, 6, 0, 0, 0], [2026, 4, 4, 23, 30, 0], [2011, 12, 30, 12, 0, 0], [2024, 2, 29, 12, 0, 0]]
ops = {}
[{ sec: 1 }, { min: 0 }, { hour: 2 }, { day: 1 }, { month: 2 }, { offset: "+01:00" }, { zone: "UTC" }, { usec: 5 }, { year: 2025 }].each { |h| ops["change #{h}"] = ->(t) { t.change(**h) } }
[{ days: 1 }, { hours: 1 }, { months: 1 }, { weeks: -1 }, { days: 0.5 }, { years: 1, seconds: 1 }, { minutes: -45 }].each { |h| ops["advance #{h}"] = ->(t) { t.advance(**h) } }
%i[beginning_of_day end_of_day middle_of_day beginning_of_hour end_of_hour beginning_of_minute beginning_of_week end_of_month beginning_of_year next_day prev_day next_month prev_month tomorrow yesterday all_day all_week seconds_since_midnight seconds_until_end_of_day to_time to_datetime utc iso8601 xmlschema to_i to_f to_r to_date dst? utc_offset zone inspect to_s as_json next_weekday on_weekend? hash midnight].each { |m| ops[m.to_s] = ->(t) { t.public_send(m) } }
[1, 3600, -3600, 0.5, 1r / 3, 1.hour, 1.day, 1.month, 90.minutes, 1.5.days, -1.week].each { |d| ops["+ #{d.inspect}"] = ->(t) { t + d }; ops["- #{d.inspect}"] = ->(t) { t - d }; ops["since #{d.inspect}"] = ->(t) { t.since(d) }; ops["ago #{d.inspect}"] = ->(t) { t.ago(d) } }
zones.each { |z| ops["in_time_zone #{z}"] = ->(t) { t.in_time_zone(z) } }
ops["localtime"] = ->(t) { t.respond_to?(:localtime) ? t.localtime : nil }
ops["round trip marshal"] = ->(t) { Marshal.load(Marshal.dump(t)) }
ops["yaml"] = ->(t) { t.to_yaml }
ops["floor"] = ->(t) { t.floor(0) if t.respond_to?(:floor) }
ops["next_occurring"] = ->(t) { t.next_occurring(:sunday) }
ops["minus same"] = ->(t) { t - t.yesterday }
show = ->(v) { case v when ActiveSupport::TimeWithZone then "TWZ #{v.iso8601(6)} #{v.zone}" when DateTime then "DT #{v.iso8601(6)}" when Time then "T #{v.iso8601(6)} #{v.zone.class}" when Range then "#{show.(v.begin)}..#{show.(v.end)}" else v.is_a?(Integer) && v.abs > 1 << 40 ? "int" : v.inspect end }
run = ->(label, &b) { out = begin show.(b.call); rescue => e; "#{e.class}: #{e.message[0, 80]}"; end; puts "#{label} | #{out}" }
inputs = {}
locals.each do |l|
  zones.each { |zn| z = ActiveSupport::TimeZone[zn]; tz = TZInfo::Timezone.get(zn)
    { "zone.local" => -> { z.local(*l) }, "zone.local later" => -> { z.local(*l) + 1.hour }, "Time in:tz" => -> { Time.new(*l, in: tz) }, "Time in:as" => -> { Time.new(*l, in: z) }, "TWZ DateTime" => -> { ActiveSupport::TimeWithZone.new(nil, z, DateTime.new(*l)) }, "TWZ Time" => -> { ActiveSupport::TimeWithZone.new(nil, z, Time.utc(*l)) }, "parse" => -> { z.parse("%04d-%02d-%02d %02d:%02d:%02d" % l) }, "strptime" => -> { z.strptime("%04d-%02d-%02d %02d:%02d:%02d" % l, "%Y-%m-%d %H:%M:%S") }, "iso8601" => -> { z.iso8601("%04d-%02d-%02dT%02d:%02d:%02d" % l) }, "at" => -> { z.at(Time.utc(*l)) }, "DateTime#in_time_zone" => -> { DateTime.new(*l).in_time_zone(z) }, "String#in_time_zone" => -> { ("%04d-%02d-%02d %02d:%02d:%02d" % l).in_time_zone(z) } }.each { |n, b| inputs["#{zn} #{n} #{l.join("-")}"] = b } }
  inputs["Time.local #{l.join("-")}"] = -> { Time.local(*l) }
  inputs["Time.utc #{l.join("-")}"] = -> { Time.utc(*l) }
  inputs["DateTime #{l.join("-")}"] = -> { DateTime.new(*l, "+02:00") }
  inputs["Time offset #{l.join("-")}"] = -> { Time.new(*l, "-04:00") }
end
inputs.each do |label, make|
  value = begin make.call; rescue => e; puts "#{label} | #{e.class}: #{e.message[0, 80]}"; next; end
  run.(label) { value }
  ops.each { |o, f| next if o == "hash"; run.("#{label} | #{o}") { f.(make.call) } }
end
