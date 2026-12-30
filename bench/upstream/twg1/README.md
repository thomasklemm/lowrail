# TWG1: a `DateTime` in a skipped hour moves ten years ahead

Rails main 71e53a6a1e (still so at d9dbdddcbe), 8-1-stable db792e9640, fix 18cfe032c3, before the rebase 47742bd6a7 (fork branch
`time-with-zone-gap-from-datetime-2`), Ruby 4.0.10, 2026-12-30. Found by Zammad's suite in the
[app-suite round](../../../docs/upstream/app-suites-2026-12-29.md): `calendar_subscriptions_spec.rb[1:3:2:1]` gets
`20360715T000000` for `20260906T010000`; the file passes with the fix.

**Cause:** 6b2c1939d2df (rails/rails 59475) moves a local time in a daylight saving gap by the gap's length, as an Integer
number of seconds, where 8.1 added `1.hour`. `DateTime + 3600` adds 3,600 days. The parent 787378823345 is right.

**Who hits it:** only `TimeWithZone.new(nil, zone, datetime)` with a local `DateTime` in UTC form. `in_time_zone`,
`TimeZone#local`, `change`, `+` and `beginning_of_day` turn the value into a `Time` first and are right on main. The
documentation tells callers to use those instead of `new`, but Rails' own tests build one from a `DateTime`, and icalendar 2.14.0
uses it for local date-times with a TZID.

**Fix:** `spring_forward_gap_for_local` (`:nodoc:`, one caller) returns a Duration, as the `1.hour` beside it.

## Results

[Repro](../app_suites/time_with_zone_gap_datetime.rb) and [gaps.rb](gaps.rb), which takes every forward transition from 1970
to 2037 in every zone, at the gap's start, its middle with a fraction of a second, its last second and outside it, each from a
`Time` and a `DateTime`:

| | local times | `DateTime` and `Time` differ | `DateTime` not moved by the gap |
| --- | --- | --- | --- |
| 8.1 | 75,460 | 0 | 566 (gaps that aren't one hour, which 59475 fixed) |
| main | 75,460 | 45,276 (every one in a gap) | 45,276 |
| fix | 75,460 | 0 | 0 |

All Active Support tests pass on Ruby 4.1.0 (7,285 runs, 435 skips). The new test fails on main.
