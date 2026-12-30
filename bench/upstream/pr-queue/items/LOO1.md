---
id: LOO1
repo: flavorjones/loofah
kind: perf
area: Loofah::DocumentDecorator
reviewer: flavorjones
thread: T-01a2c68a-5ee2-7185-82f3-a9c06592128c
branch: thomasklemm/include-scrub-behavior
head: "271e10a5bbb6968f0bff288e848d5225e2910602"
base: main
built_on: "4d6fe93eb6e3cff8e9d89bedaa8e34fce30fa007"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
ci: {head: "271e10a5bbb6968f0bff288e848d5225e2910602", ran: ["bundle exec rake rubocop", "bundle exec rake test (Ruby 4.1.0)", "rails-html-sanitizer 62c7c83: bundle exec rake test with this checkout (on 25dba37)"], skipped: ["Ruby 3.2 to 3.4, JRuby, TruffleRuby: not installed"]}
contributing: "no CONTRIBUTING, no PR template. CHANGELOG entries under the unreleased version. The CI lints with rake rubocop, tests on MRI, JRuby and TruffleRuby and runs the rails-html-sanitizer suite against the change."
impact: "Campfire wall, four runs: bot message list ZJIT -8.1% to -12.9%, YJIT -5.0% to -8.2%; mix ZJIT -2.1% to -4.2% (one A/A of -5.6%, the others under 1%), YJIT -1.4% to -3.4%. Writebook GET book, ZJIT -6.2% / -7.9%. Discourse ProcessPost -2.5% to -4.3%. Nothing outside noise in Loomio, Hackatime, Fizzy. Per scrub -56% to -57% interpreter, -66% to -67% YJIT and ZJIT instructions (A/A at most 0.35%)."
evidence: [bench/upstream/runtime_classes/timing-20261230.tar.xz, bench/upstream/runtime_classes/callgrind-20261230.tar.xz, bench/upstream/runtime_classes/percall-20261230.tar.xz, bench/upstream/runtime_classes/events-20261230.tar.xz, bench/upstream/runtime_classes/loofah.patch, bench/upstream/runtime_classes/loofah_probe.rb]
rank:
risky: true
state: held
pr:
note: "2026-12-30: rejected in review, do not propose. A scrub! defined by a fragment subclass or patched into Nokogiri wins over the included module, and the fragment comes back unsanitized (bench/upstream/runtime_classes/loofah_conflict.rb, reproduced by the coordinator); base sanitizes it. Next idea, for the maintainer to judge first: a string-in, string-out path for built-in scrubbers that skips the decorators and leaves the node API alone. Pruning a short HTML5 comment on 4d6fe93, Ruby 4.1.0, CPU time, median of 25: YJIT 269 to 115 µs (A/A 279), ZJIT 274 to 112 (268), interpreter 312 to 140 (321); 824 to 323 objects (loofah_string_time.rb). Neon could not review: the monthly Gemini allowance is used up. Local branch only, not pushed. Held for Thomas: plain Nokogiri nodes gain scrub!, which the maintainer's open PR 293 tests against, so ask him before opening. Before opening: a review of the current head, Ruby 3.2 to 3.4, JRuby and TruffleRuby, wall time on a1.xxlarge, Ruby master. Record: docs/upstream/runtime-classes.md."
passes:
  - {reviewer: astra, orb: TU-035NkG5E4RGHHqnb2QvSQM, head: "271e10a5bbb6968f0bff288e848d5225e2910602", date: 2026-12-30, verdict: changes, open: "reviewed as b20e66683, the same patch on 4d6fe93: a conflicting scrub! skips sanitization, also through Rails' safe-list sanitizer; five other shapes keep neither the API nor the safety"}
  - {reviewer: astra, orb: T-01a2c68a-5ee2-7185-82f3-a9c06592128c, head: "25dba3757fa256a9001f5fbdf47eb291b045b6d8", date: 2026-12-30, verdict: changes, open: "Two missed scrubs, neither reachable from HTML input alone: a scrub! patched into Nokogiri's classes wins over Loofah's, and an app's own decorators on a Loofah document apply in another order. No installed gem does either. 1,634 rows on Nokogiri 1.19.7 and 1.20.0 match otherwise. Adopted in 271e10a5bb: the includes moved to loofah.rb, the commit message and the body without the claims that output never changes. Not adopted: the reviewer would keep the decorators unless the maintainer accepts the trade."}
---

# Include `scrub!` in Nokogiri's nodes instead of extending each one

Loofah extends the nodes and node sets of its documents with `scrub!`. That gives each one a singleton class, even when it sanitizes a short comment.

This includes the same two modules in `Nokogiri::XML::Node` and `Nokogiri::XML::NodeSet` once instead.

| Instructions on Ruby 4.1 with YJIT | Before | After |
| --- | ---: | ---: |
| `:prune` a comment of three paragraphs | 1,678,681 | 558,730 |
| `:prune` one line | 531,770 | 180,343 |
| `text` of the comment | 529,924 | 297,179 |

Plain Nokogiri nodes and node sets now respond to `scrub!` too, and a `scrub!` that another library adds to them can take precedence over Loofah's. Unlike #293, this needs no call to `acts_as_loofah`. If you'd rather keep `scrub!` off other documents, please close this.
