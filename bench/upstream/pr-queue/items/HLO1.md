---
id: HLO1
repo: rails/rails
kind: fix
area: Active Record has_one counter caches
thread: T-01a2d6d5-2a20-73f8-bc6c-4df26dce3358
base: main
state: held
impact: "With a counter cache and optimistic locking, removing a reloaded profile makes the next save of its owner fail on main. 8.1.4.1 saves with the wrong count."
evidence: [bench/upstream/merge_hunt_2026_12_30/lock-version-has-one-20270102.tar.xz]
note: "2027-01-02: local trials only. Restoring the inverse misses associations without one. Passing the owner miscounts after becomes."
passes: []
---

# Keep the owner current when removing a has_one record

## For Thomas

`user.profile.reload; user.profile = nil; user.update!(name: "New")` raises `StaleObjectError` even with an inverse. With an explicit foreign key and no inverse, the reload is unnecessary. A fix must preserve real conflicts, including across rollbacks.
