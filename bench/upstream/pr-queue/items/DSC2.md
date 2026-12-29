---
id: DSC2
repo: discourse/discourse
kind: fix
area: "app/models/post_mover.rb: moving posts to a message"
reviewer:
thread: T-01a2c1fd-72ef-72fd-be1c-f9d69fda5622
branch: thomasklemm/post-mover-frozen-string
head: "11989e023b05142fe1edb85d15e17cefabe8af92"
base: main
built_on: "7e08448537b4d826ac0ddd90941e052c997b373e"
introduced_by: "66901f67f6"
depends_on: []
stacked_on:
alternative_of:
impact: "On Ruby 4.1, moving posts to a message raises FrozenError. Discourse's Gemfile still pins Ruby ~> 4.0.0, so no supported install is affected yet."
evidence: [docs/upstream/ruby-4.1-heavy-apps.md]
rank: 30
risky: false
state: in-review
note: "2026-12-29: found by the Ruby 4.1.0 heavy app run. DECISIONS rules out fixes in single apps for Rails main breakage; this is Ruby 4.1 breakage and the coordinator asked for it. Thomas signed the CLA and approved opening after review; the coordinator opens it. Tested on 7e08448537 with one lock: post_mover_spec 152 examples, without the fix 0 failures on 4.0.10 and 17 on 4.1.0 (all FrozenError), with it 0 on both. A search of core and bundled plugins found no other in-place change to a Symbol#to_s string. Bundled plugin specs without system specs on 4.1.0: 24,518 examples, 133 failures, none a FrozenError; rerun on both Rubies, 82 fail on both and 50 only on 4.1.0, all discourse-ai document extraction, whose sandbox cannot read libruby.so of a shared-library Ruby in the home directory (they pass with libdir readable). No new spec: the 17 existing ones cover it. No AI policy found in CONTRIBUTING, AGENTS.md or the Meta guide."
passes: []
---

# FIX: Prevent moving posts to a message from failing on Ruby 4.1

On Ruby 4.1, moving posts to a message fails with `FrozenError: can't modify frozen String: "existing_topic"`. `Symbol#to_s` returns a frozen string there ([Feature #22137](https://bugs.ruby-lang.org/issues/22137)), and `PostMover` changes that string with `sub!` to build the translation key for the moderator post.

This assigns the result of `sub` instead, so the key is the same as before on every Ruby version. The existing examples in `post_mover_spec.rb` that move posts to a message fail on Ruby 4.1 without this change and pass with it.
