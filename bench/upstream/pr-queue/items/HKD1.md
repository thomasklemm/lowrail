---
id: HKD1
repo: rails/rails
kind: fix
area: "Active Record, schema loading"
reviewer: "matthewd (59530), adrianna-chang-shopify (58437)"
base: main
built_on: "93b40e3e7ae27a7bd354f8e3b2ee091256d73dd9"
introduced_by: 58437
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d35f-9691-7066-9822-3e337921311c
evidence: [bench/upstream/hkd1, bench/upstream/sld1]
impact: "Unreleased 8.2 regression: a model whose private load_schema! calls attribute or normalizes blocks for good when threads use it and an STI subclass for the first time, without any failure. 8.1.4.1 doesn't block."
rank: 60
risky: true
state: held
pr:
note: "2027-01-02: held, nothing built. Rails never resets a schema during a load. Of the gems and apps we found, only active_record_normalizers does on current Rails: GitHub only, 0 stars, no public users found. It blocks main at the 1st model and works on 8.1.4.1. SLD1 doesn't fix it. Three more lines on SLD1 would end the cycle between parent and subclass, but the one between the schema monitor and GeneratedAttributeMethods::LOCK stays and needs a new lock order, as SGM1 does. Unblocked by a used gem or an app that does this, or if rails/rails 46205 (callbacks after the schema load) is merged. The same hook without a guard also recurses endlessly on main, with one thread. Found by Opus while reviewing SLD1."
passes: []
---

# Let a model declare attributes while its schema loads

No change is built. The evidence README has who can hit it, the cause and the reason.
