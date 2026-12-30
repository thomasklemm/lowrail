---
id: RHS1
repo: rails/rails-html-sanitizer
kind: perf
area: Rails::HTML::Concern::ComposedSanitize#sanitize
reviewer: flavorjones
thread: T-01a2c68a-5ee2-7185-82f3-a9c06592128c
branch: thomasklemm/undecorated-sanitize
head: "5b041a586e7d97b3f832f31c16dcc49d498130e9"
base: main
built_on: "62c7c8334fb5faf5e1ecf818107c687f95767132"
introduced_by:
depends_on: []
stacked_on:
alternative_of: LOO1
ci: {head: "5b041a586e7d97b3f832f31c16dcc49d498130e9", ran: ["the test suite on Ruby 4.1.0 with Nokogiri 1.20.0: 472 runs, 0 failures", "the same with Nokogiri 1.19.5, by the safety reviewer", "rubocop with the repository's rules"], skipped: ["Ruby 3.2 to 3.4, ruby-head, JRuby and TruffleRuby suites: not run"]}
contributing: "CONTRIBUTING: topic branch, tests, bundle exec rake test. It doesn't mention AI or a CLA. Changes carry a CHANGELOG entry under next / unreleased."
impact: "Per call, Callgrind instructions: a comment -48.0% interpreter, -57.9% YJIT, -58.4% ZJIT, 749 to 291 objects; plain text -15.0% / -21.2% / -22.6%; a custom scrubber +1.3% (A/A at most 0.17%). Campfire bot message list, wall, quiet round: ZJIT -5.3% (A/A -1.1%; PATCH message -3.7%, A/A +0.3%), YJIT -3.2% (A/A -0.3%, but operations that don't sanitize moved -2.1% to -2.7%), interpreter -2.7% (A/A -3.2%). A loaded round found nothing outside its interval. Writebook's book page: no change."
evidence: [bench/upstream/runtime_classes/sanitizer-20261230.tar.xz, bench/upstream/runtime_classes/sanitizer.patch, bench/upstream/runtime_classes/sanitizer_short.patch, bench/upstream/runtime_classes/sanitizer_probe.rb, bench/upstream/runtime_classes/sanitizer_body.rb]
rank:
risky: true
state: held
pr:
note: "2026-12-30: dropped. Thomas left the choice to the coordinator: whole requests barely move, and an app that patches the scrubbers could get unsanitized output. Look again only if an app's requests clearly gain. Local branch only, not pushed. This head fails the readability gate: the shape reviewer rates it L3, and it took three exactness rounds where DECISIONS allows two. Held for Thomas: take the shorter version (sanitizer_short.patch: 22 library lines instead of 26, L2, more gaps) or drop it, since only Campfire under ZJIT shows an effect and only in one round. The review by the other model is open: OpenAI's checks refused Astra, so Opus took its question too. Before opening: that review, a new review of any changed head, Ruby 3.2 to 3.4, ruby-head, JRuby and TruffleRuby, wall time on a1.xxlarge. Record: docs/upstream/runtime-classes.md."
passes:
  - {reviewer: opus, orb: TU-035NlWptQIVCnmvDV3h9y1, head: "5b041a586e7d97b3f832f31c16dcc49d498130e9", date: 2026-12-30, verdict: approve, open: "Question: can any input come back less sanitized. Nothing from ordinary input, options or subclassing. Patches of Loofah's or this gem's internals can still differ, listed in the record. Asked changes on 6698792 and db6af01. Nit not adopted: the CHANGELOG says every node, which is slightly too broad."}
  - {reviewer: opus, orb: TU-035NlWBECLnOKrN8pKYe4Z, head: "5b041a586e7d97b3f832f31c16dcc49d498130e9", date: 2026-12-30, verdict: changes, open: "Question: would the maintainers want it. L3: remove the singleton check, preferably the decorator check too. Would propose that version only if apps show an effect, without asking the maintainer first. Not adopted, because the brief wants scrubbers that call scrub! on nodes to keep working."}
---

# Don't decorate every node when sanitizing

Loofah extends each node and node set of its documents with `scrub!`, so each one gets a singleton class. `PermitScrubber`, `TargetScrubber` and `TextOnlyScrubber` never call `scrub!` on the nodes they visit.

`sanitize` now drops these decorators from its own document when one of the three does the scrubbing. Custom scrubbers, scrubbers with singleton methods, sanitizers that override a step, and documents with another decorator next to Loofah's work as before.

| Instructions on Ruby 4.1 with YJIT | Before | After |
| --- | ---: | ---: |
| `sanitize` a comment of three blocks | 1,652,411 | 695,444 |
| `sanitize` one line | 453,175 | 255,582 |
| `strip_tags` on the comment | 2,464,994 | 880,983 |
| `sanitize` plain text | 229,758 | 181,076 |
| `sanitize` the comment with a custom scrubber | 1,654,457 | 1,676,787 |

Code that patches this gem's scrubbers or steps to call `scrub!` on nodes now raises `NoMethodError`. Patches of `Loofah::ScrubBehavior`, and decorators that replace Loofah's or are registered for `Nokogiri::XML::Element`, no longer apply here.
