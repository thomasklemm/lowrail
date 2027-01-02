---
id: AMS1
repo: rails-api/active_model_serializers
kind: perf
area: ActiveModel::Serializer#initialize
reviewer:
thread: T-01a2c68a-5ee2-7185-82f3-a9c06592128c
branch: thomasklemm/scope-name-once-per-class
head: "64c45e71e195755917e169832db12446a7624e30"
base: 0-10-stable
built_on: "6934c8bd"
introduced_by: 1661
depends_on: []
stacked_on:
alternative_of:
ci: {head: "64c45e71e195755917e169832db12446a7624e30", ran: ["bundle exec rake (isolated, test, rubocop) in all 19 cells of the CI matrix: tests pass, rubocop FAILS in every cell (Style/SignalException)"], skipped: ["ruby-head, JRuby, TruffleRuby: not in the matrix, not run"]}
contributing: "CONTRIBUTING: tests, CHANGELOG entry, squashed commit, the suite on the supported Rubies, VERSION untouched. PR template with Purpose, Changes, Caveats, Related GitHub issues, Additional helpful information. No CLA. Neither mentions AI."
impact: "145M downloads, 107M of them 0.10. Mastodon, wall, measured on 3490a3b2 and not repeated: public timeline YJIT -15.1% / -12.5%, ZJIT -7.3% / -7.4%; 14 operations YJIT -5.9% / -4.5%. This head, per serializer with a scope_name: -43% instructions under YJIT on 4.1.0, -41% on 4.0.10. Cost: +9% to +12% for a serializer without one whose class, or a parent of it, is also used with one."
evidence: [bench/upstream/runtime_classes/ams1-round2-20270102.tar.xz, bench/upstream/runtime_classes/ams_included.patch, bench/upstream/runtime_classes/ams_alias_probe.rb, bench/upstream/runtime_classes/ams1-rework-20270101.tar.xz, bench/upstream/runtime_classes/ams1-final-20270102.tar.xz, bench/upstream/runtime_classes/ams.patch, bench/upstream/runtime_classes/ams_body.rb, bench/upstream/runtime_classes/ams_subclass_body.rb, bench/upstream/runtime_classes/ams_probe.rb, bench/upstream/runtime_classes/ams_edge_probe.rb, bench/upstream/runtime_classes/ams_dispatch_probe.rb, bench/upstream/runtime_classes/ams_fuzz.rb, bench/upstream/runtime_classes/ams_matrix.sh]
rank:
risky: true
state: held
pr:
note: "2027-01-02: dropped by the coordinator, who reproduced the crash on Ruby 3.4.13 with Rails 8.1. Thomas can overrule it. Do not open this head: alias_method on method_missing after the class was first used recurses until SystemStackError, which a prepended module cannot avoid, and RuboCop fails. The alternative (ams_included.patch) has no crash but makes every serializer without a scope_name 9% to 13% dearer, on 4.0.10 too. The body below belongs to this head and was not approved. Local branch only, not pushed. Record: docs/upstream/runtime-classes.md."
passes:
  - {reviewer: astra, orb: T-01a2c68a-5ee2-7185-82f3-a9c06592128c, head: "16d55bbed236ccf0cbf6238ed764b692b599167e", date: 2026-12-30, verdict: changes, open: "A module extended onto a serializer after it was built wins over the scope: with a nil scope and attribute(:secret, if: :current_user), base omits the attribute and the head shows it when the module forwards current_user to the model. No singleton-free version keeps that order. Adopted in bfe662e4: history (1661, not 1675), commit message, body and caveats. Not adopted: the reviewer would drop the change unless the maintainers accept the narrower contract. Readability L2."}
  - {reviewer: neon, orb: TU-035P20vsndk9Jck7DLUCOH, head: "86299143410bfe8b0200d2ae145a061571267f58", date: 2027-01-01, verdict: changes, open: "A test failed RuboCop on Ruby 3.0 to 3.4, uninitialized variable warnings on 2.4 to 2.7, FrozenError on frozen serializer classes, wrong figures in the body. All fixed in 1532dfa1."}
  - {reviewer: neon, orb: TU-035P20vsndk9Jck7DLUCOH, head: "1532dfa10e8e1bd2c48dac908eafd516b8fa5fda", date: 2027-01-01, verdict: approve, open: "One caveat was worded wrongly; fixed."}
  - {reviewer: astra, orb: TU-035P2GtcWlL8EdoBIL1oLh, head: "1532dfa10e8e1bd2c48dac908eafd516b8fa5fda", date: 2027-01-01, verdict: changes, open: "A module extended before super could show an attribute base hides, and a one-argument respond_to? raised. Both fixed in bcafd706."}
  - {reviewer: neon, orb: TU-035P20vsndk9Jck7DLUCOH, head: "bcafd706618024dadfca1597869e21fee57bc2c5", date: 2027-01-01, verdict: approve, open: "One helper instead of two; adopted in c2354793."}
  - {reviewer: astra, orb: TU-035P2GtcWlL8EdoBIL1oLh, head: "bcafd706618024dadfca1597869e21fee57bc2c5", date: 2027-01-01, verdict: changes, open: "On Ruby 2.4 and 2.7 a serializer with its own respond_to? and defined?(current_user) lost an attribute. Fixed in c2354793 with the reviewer's check; no test in the PR covers it on 4.1.0."}
  - {reviewer: astra, orb: TU-035P2GtcWlL8EdoBIL1oLh, head: "c2354793c287d3fd4f814af3a0dc2b0f01d6a65d", date: 2027-01-01, verdict: approve, open: "Without the instruction figures, which were still running."}
  - {reviewer: neon, orb: TU-035P20vsndk9Jck7DLUCOH, head: "c2354793c287d3fd4f814af3a0dc2b0f01d6a65d", date: 2027-01-01, verdict: changes, open: "RuboCop on Ruby 2.4 to 2.7 and one extra object per serializer. Its helper was adopted verbatim in 3490a3b2. It gave no verdict on later heads: Gemini refused twice."}
  - {reviewer: astra, orb: TU-035P2GtcWlL8EdoBIL1oLh, head: "f43cdae3cd77f5111b374bcb5e5e1e0a2fae2186", date: 2027-01-02, verdict: approve, open: "Code, commit message and the body of that time, after two corrections to it. Recounted the YJIT levels from the raw files."}
  - {reviewer: opus, orb: TU-035P5GuzeqD9XEoait14fx, head: "f43cdae3cd77f5111b374bcb5e5e1e0a2fae2186", date: 2027-01-02, verdict: changes, open: "In Neon's place, because Gemini refused. Approved the code; two sentences of the body were wrong (what #1661 fixed, and the cost for subclasses). Its texts and two tests adopted verbatim in 31bfc3f0. Declined: dropping the frozen check, which Neon asked for."}
  - {reviewer: astra, orb: TU-035P2GtcWlL8EdoBIL1oLh, head: "31bfc3f09aaefa01740127f65bcede0192927bd1", date: 2027-01-02, verdict: changes, open: "Approved the body. The new test failed RuboCop; its one-line replacement is the only change in beb8d5ee, so the approval carries over."}
  - {reviewer: astra, orb: TU-035P2GtcWlL8EdoBIL1oLh, head: "beb8d5ee5f6c90cf75b4f195be02e414bdf7d14c", date: 2027-01-02, verdict: approve, open: "Verdict on 31bfc3f0 with its replacement adopted word for word; not reviewed again."}
  - {reviewer: thermos-astra, orb: T-01a19978-214a-7547-8319-0117b72a0dc7, head: "beb8d5ee5f6c90cf75b4f195be02e414bdf7d14c", date: 2027-01-02, verdict: changes, open: "Run by the coordinating thread. A module prepended after first use wins over the scope, dup keeps it, def s.method_missing wins, the scope method takes arguments; a to_str name raises. All reproduced; fixed in 64c45e71 except def s.method_missing, which the body names."}
  - {reviewer: thermos-opus, orb: TU-035P6kh679Wwp3Y8ahPPtp, head: "64c45e71e195755917e169832db12446a7624e30", date: 2027-01-02, verdict: changes, open: "An alias of method_missing or respond_to_missing? made after first use recurses; RuboCop fails; the body leaves the crash out. Both reproduced. Would include the module once instead, or drop the PR if its cost is not acceptable. Astra's thermos review (TU-035P6kej74yYlOjYIXU89P) gave no verdict: OpenAI's checks refused it."}
---

# Avoid a singleton class for each serializer with a scope_name

#### Purpose

Controllers set `scope_name` to `:current_user` by default. A serializer that doesn't already respond to that name defines it on itself. Each instance then has its own singleton class, so successive instances of one serializer have different classes for method lookup.

| Instructions to build and serialize a small post, Ruby 4.1 with YJIT | Before | After |
| --- | ---: | ---: |
| `scope_name` set, not read | 91,507 | 52,474 |
| `scope_name` set, read once | 101,377 | 56,913 |
| No `scope_name`, class also used with one | 42,702 | 47,023 |

#### Changes

The serializer class now gets a module prepended that looks the name up on each instance. An instance still answers only its own `scope_name`. The singleton method stays for extended instances, frozen classes, private or protected methods of that name, and classes that override `respond_to?` or got another module prepended later.

#### Caveats

- Code that changes one instance can now override the scope: a `method_missing` defined on it (`def serializer.method_missing`), a module included in its singleton class, or extending it without `Serializer#extend`, such as through `Kernel.instance_method(:extend)`. So can changing a serializer class while one of its instances is in use. An attribute with `if: :current_user` can then appear where it was left out before.
- On Ruby before 3.0, a module included in a serializer class after the class was used can have its `method_missing` ignored, because Ruby keeps the old `super` target.
- `Marshal.dump` no longer raises because of the scope method, and `methods` no longer lists it.
- A class used both with and without a `scope_name` takes more instructions without one, as the last row shows. So does a subclass of a class used with one. Other classes take about as many as before.

#### Related GitHub issues

#1661 moved this method from the serializer class to each instance.

#### Additional helpful information

The tests added here also pass without the change.
