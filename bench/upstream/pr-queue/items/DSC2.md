---
id: DSC2
repo: discourse/discourse
kind: fix
area: "app/models/post_mover.rb: moving posts to a message"
reviewer:
thread: T-01a2c1fd-72ef-72fd-be1c-f9d69fda5622
branch: thomasklemm/post-mover-frozen-string
head: "f38142358f3fcc3effa58d9ba33091347a4e871f"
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
state: ready
pr: 48835
note: "2026-12-29: head f38142358f replaces 11989e023b with the two replacements from the Astra review, adopted verbatim (code lines 713-714 and the body); post_mover_spec and lint rerun on it with the results below. The plugin spec run used 11989e023b. 2026-12-29: found by the Ruby 4.1.0 heavy app run. DECISIONS rules out fixes in single apps for Rails main breakage; this is Ruby 4.1 breakage and the coordinator asked for it. Thomas signed the CLA and approved opening after review; the coordinator opens it. Tested on 7e08448537 with one lock: post_mover_spec 152 examples, without the fix 0 failures on 4.0.10 and 17 on 4.1.0 (all FrozenError), with it 0 on both. A search of core and bundled plugins found no other in-place change to a Symbol#to_s string. Bundled plugin specs without system specs on 4.1.0: 24,518 examples, 133 failures, none a FrozenError; rerun on both Rubies, 82 fail on both and 50 only on 4.1.0, all discourse-ai document extraction, whose sandbox cannot read libruby.so of a shared-library Ruby in the home directory (they pass with libdir readable). No new spec: the 17 existing ones cover it. No AI policy found in CONTRIBUTING, AGENTS.md or the Meta guide."
ownership: {date: 2026-12-29, checked: ["open PRs naming 66901f67f6","open PRs naming create_moderator_post_in_original_topic that change app/models/post_mover.rb"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a2c363-58f9-719a-8fd9-f8ff30fedd4f, head: "11989e023b05142fe1edb85d15e17cefabe8af92", date: 2026-12-29, verdict: changes, open: "logic exact; replace the reassignment inside a conditional modifier with a ternary; body names only the existing-message error and claims the same key on every Ruby version, exact replacement text given"}
  - {reviewer: astra, orb: T-01a2c363-58f9-719a-8fd9-f8ff30fedd4f, head: "f38142358f3fcc3effa58d9ba33091347a4e871f", date: 2026-12-29, verdict: approve, open: "Verdict carried over from 11989e023b: approve with the two verbatim replacements, subject to rerunning focused specs and lint, both done. Reviewer ran Enum and PostMover with stubbed dependencies on 4.0.10 and 4.1.0 for base, head and replacement (same keys and post types), and a Prism scan of 13,858 files found no second reachable case; suite and plugin results are the builder's."}
  - {reviewer: thomas, head: "f38142358f3fcc3effa58d9ba33091347a4e871f", date: 2026-12-29, verdict: approve, open: "Approved in advance: asked whether the PR should go out once reviewed, he said yes, and he signed the CLA. He saw a prose summary of the fix, not this diff or text."}
  - {reviewer: neon, orb: TU-035NL5rTImDmqI9RBDSC0K, head: "f38142358f3fcc3effa58d9ba33091347a4e871f", date: 2026-12-29, verdict: approve, open: "after opening; standalone run of PostMover, not the spec suite. Body permalink cut off at L1518, corrected to L1523; optional: keep the variable name instead of the ternary, not done"}
---

# FIX: Prevent moving posts to a message from failing on Ruby 4.1

On Ruby 4.1, moving posts to an existing message fails with `FrozenError: can't modify frozen String: "existing_topic"`. Moving them to a new message fails on `"new_topic"`. `Symbol#to_s` returns a frozen string on Ruby 4.1 ([Feature #22137](https://bugs.ruby-lang.org/issues/22137)), and `PostMover` calls `sub!` on it to build the translation key for the moderator post.

This uses `sub` instead, so [`Topic#move_posts`](https://github.com/discourse/discourse/blob/7e08448537b4d826ac0ddd90941e052c997b373e/app/models/topic.rb#L1492-L1523) gets the same moderator post text as on Ruby 4.0. The existing examples for new and existing messages in `post_mover_spec.rb` fail on Ruby 4.1 without the fix and pass with it.
