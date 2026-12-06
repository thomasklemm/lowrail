# TN1 superseded by ruby/ruby 16469 (2026-12-06)

ruby/ruby 16469 (khasinski) was merged by mame on 2026-12-05 as caec4ad00d, with our commit c00e168f8f.

- Every line ruby/ruby 20208 (head 2e061793aa) changes in time.c relative to its merge base is in master 68fc27103c.
- 20208's extra tests not in master (more -05:00 rows, a year-3e9 local time, Auckland via Time.local) are in
  [extra_test.rb](extra_test.rb): 3 tests / 11 assertions pass on master 68fc27103c; on Ruby 4.0.7 all 3 fail
  (control). test_time.rb and test_time_tz.rb on master: 265 tests, 0 failures.
- Closed at Thomas's request with https://github.com/ruby/ruby/pull/20208#issuecomment-7456604343
