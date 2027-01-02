---
id: HMA1
repo: rails/rails
kind: fix
area: Active Record partially selected has_one owners
thread: T-01a2d64d-638c-739b-8b97-a6836092e721
base: main
state: held
impact: "Removing a profile with a counter cache from a user loaded with select(:id) raises on main, even without optimistic locking. On 8.1.4.1 it removes the row but leaves the count high."
evidence: [bench/upstream/merge_hunt_2026_12_30/lock-version-has-one-20270102.tar.xz, bench/upstream/merge_hunt_2026_12_30/hma1-partial-owner-20270102.tar.xz]
note: "2027-01-02: hold partial.patch before review. After build_profile and a failed save the old profile is gone. Test explicit removal separately."
passes: []
---

# Allow removing a has_one record without selecting the counter

## For Thomas

With `dependent: :destroy` and an inverse, `User.select(:id).find(1).profile = nil` raises `MissingAttributeError` and leaves the row in place. Loading the whole user works.
