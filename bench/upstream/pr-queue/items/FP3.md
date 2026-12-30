---
id: FP3
repo: rails/rails
fork: thomasklemm/rails
kind: fix
area: Action Pack controller callback conditions
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
branch: preserve-controller-conditions
head: "3f612bde383c3a535351876e4443988f0188367d"
base: main
built_on: "d0b049e3135e607a48c359957869917320914601"
impact: "Sharing an if: array silently limits a later callback to show. A frozen array raises at class definition on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/callbacks.rb, bench/upstream/forgotten-places-1230/conditions.rb, docs/upstream/forgotten-places-1230.md]
rank: 5
risky: false
contributing: "Read CONTRIBUTING and template. One change, explain why, failing regression test, no CHANGELOG for minor fixes. No CLA, sign-off or AI disclosure requested there. No AI_POLICY found."
ci: {head: "3f612bde383c3a535351876e4443988f0188367d", ran: ["cd actionpack && PARALLEL_WORKERS=2 BUNDLE_GEMFILE=$PWD/../../ControllerGemfile bin/test (component bundle, 4689 runs, no skips)", "rubocop _1.90.0_ actionpack/lib/abstract_controller/callbacks.rb actionpack/test/controller/filters_test.rb"], skipped: ["Full Rails bundle and hosted Buildkite not run."]}
state: reviewed
pr:
note: "2026-12-30: Thomas told us to open it. Waits for a free slot, because GitHub allows 15 open Rails PRs per author."
ownership: {date: 2026-12-30, checked: ["open PRs naming _normalize_callback_option that change actionpack/lib/abstract_controller/callbacks.rb"], hits: []}
passes:
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "3f612bde383c3a535351876e4443988f0188367d", date: 2026-12-30, verdict: approve, open: "Verified test failure, Rack behavior, callback variants, mailer, with_options, order and distinction from outer hash reuse. Exact draft approved. No blockers."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "3f612bde383c3a535351876e4443988f0188367d", date: 2026-12-30, verdict: approve, open: "Opus 5.6 verified draft examples and 683 unchanged unshared traces including skips and conversions. Exact draft approved. No blockers."}
  - {reviewer: thomas, head: "3f612bde383c3a535351876e4443988f0188367d", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; told us to go with it"}
---

# Leave shared controller callback conditions unchanged

When two callbacks share an `if:` array, `only:` on the first callback also limits the second:

```ruby
conditions = [:signed_in?]
before_action :load_post, only: :show, if: conditions
before_action :audit, if: conditions
```

For a signed-in user, `audit` should run on `index` too, but it only runs on `show`. If the array is frozen, defining the first callback raises `FrozenError`.

Build a new array with the action filter first instead of prepending it to the caller's array. This also covers `except:` with `unless:`.

## For Thomas

`_normalize_callback_option` prepends an action filter to the caller's array. `only:` with `if:` and `except:` with `unless:` share the code. The plain callback works. Active Model already builds a separate array for its extra after-callback condition. See the linked record for the distinction from earlier fixes for reused options hashes.
