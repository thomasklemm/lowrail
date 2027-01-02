---
id: AMS1
repo: rails-api/active_model_serializers
kind: perf
area: ActiveModel::Serializer#initialize
reviewer:
thread: T-01a2c68a-5ee2-7185-82f3-a9c06592128c
branch: thomasklemm/scope-name-once-per-class
head: "beb8d5ee5f6c90cf75b4f195be02e414bdf7d14c"
base: 0-10-stable
built_on: "6934c8bd"
introduced_by: 1661
depends_on: []
stacked_on:
alternative_of:
ci: {head: "beb8d5ee5f6c90cf75b4f195be02e414bdf7d14c", ran: ["bundle exec rake (isolated, test, rubocop) in all 19 cells of the CI matrix, Ruby 2.4 to 3.4 and Rails 4.2 to 8.1, with and without the change: bench/upstream/runtime_classes/ams_matrix.sh"], skipped: ["ruby-head, JRuby, TruffleRuby: not in the matrix, not run"]}
contributing: "CONTRIBUTING: tests, CHANGELOG entry, squashed commit, the suite on the supported Rubies, VERSION untouched. PR template with Purpose, Changes, Caveats, Related GitHub issues, Additional helpful information. No CLA. Neither mentions AI."
impact: "145M downloads, 107M of them 0.10. Mastodon, wall, two cohorts: public timeline YJIT -15.1% / -12.5%, ZJIT -7.3% / -7.4%; notifications YJIT -9.8% / -12.8%, ZJIT -9.9% / -7.9%; account statuses YJIT -10.6% / -10.3%, ZJIT -6.0% / -6.7%; 14 operations YJIT -5.9% / -4.5%, ZJIT -3.4% / -2.8%. Per serializer with a scope_name -47% instructions under YJIT. Cost: +9% to +13% for a serializer without a scope_name whose class, or a parent of it, is also used with one, on 4.0.10 too."
evidence: [bench/upstream/runtime_classes/ams1-rework-20270101.tar.xz, bench/upstream/runtime_classes/ams1-final-20270102.tar.xz, bench/upstream/runtime_classes/ams.patch, bench/upstream/runtime_classes/ams_body.rb, bench/upstream/runtime_classes/ams_subclass_body.rb, bench/upstream/runtime_classes/ams_probe.rb, bench/upstream/runtime_classes/ams_edge_probe.rb, bench/upstream/runtime_classes/ams_dispatch_probe.rb, bench/upstream/runtime_classes/ams_fuzz.rb, bench/upstream/runtime_classes/ams_matrix.sh]
rank:
risky: true
state: held
pr:
note: "Local branch only, not pushed. The coordinating thread reports that Thomas approved the PR on 2027-01-01, before this head existed. Held for one decision: on 4.0.10 a class used with and without a scope_name, or a subclass of one used with it, takes 11% to 12% more instructions without one. The cause is known (respond_to_missing? runs for each attribute the serializer doesn't define) and the body says it. Counts and timings ran on 3490a3b2; its library code has one more comment line. Not run: wall time on a1.xxlarge, benchmark-ips, Ruby master. Mastodon takes no AI contributions; this targets the gem only. Record: docs/upstream/runtime-classes.md."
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
---

# Avoid a singleton class for each serializer with a scope_name

#### Purpose

Controllers set `scope_name` to `:current_user` by default. A serializer that doesn't already respond to that name defines it on itself. Each instance then has its own singleton class, so successive instances of one serializer have different classes for method lookup.

| Instructions to build and serialize a small post, Ruby 4.1 with YJIT | Before | After |
| --- | ---: | ---: |
| `scope_name` set, not read | 92,456 | 49,373 |
| `scope_name` set, read once | 102,941 | 53,760 |
| No `scope_name`, class also used with one | 41,769 | 47,118 |

#### Changes

The serializer class now gets a module prepended that looks the name up on each instance. An instance still answers only its own `scope_name`. The singleton method stays for extended instances, frozen classes, private or protected methods of that name, and classes that already override `respond_to?` when the module would first be prepended.

#### Caveats

- Code that changes method lookup in other ways, such as including a module in an instance's singleton class or changing a serializer class after it was used, can now override the scope, so an attribute with `if: :current_user` can appear where it was left out before.
- `dup` now keeps the scope method, `Marshal.dump` no longer raises because of it, and `methods` no longer lists it.
- A class used both with and without a `scope_name` takes more instructions without one, as the last row shows. So does a subclass of a class used with one. Other classes take about as many as before.

#### Related GitHub issues

#1661 moved this method from the serializer class to each instance.

#### Additional helpful information

The tests added here also pass without the change.
