---
id: CVW1
repo: rails/rails
kind: fix
area: Active Support fetch_multi pending writes
base: main
thread: T-01a2c7cc-c9e2-74e0-b878-a709c840b33e
state: held
evidence: [bench/upstream/cmn1/versions.rb]
impact: "Two instances of the same row can leave old content cached under the current version. Reproduced with an empty cache on 8.1.4.1 and main."
note: "Separate from CMN1. Run versions.rb cold. No patch: decide which equal key owns the pending write before changing fetch_multi across stores."
---

# Keep a pending cache write with the record version that produced it

With cache versioning enabled, read a row twice and update only the first instance. On an empty cache,
`fetch_multi(current, old, &:title)` leaves `read(current)` returning the old title and `read(old)` missing.
The pending writes Hash retains the first equal key and replaces its value with the second result.
Memory, Memcached and both Redis configurations reproduce this on 8.1.4.1, main and the CMN1 branch.
