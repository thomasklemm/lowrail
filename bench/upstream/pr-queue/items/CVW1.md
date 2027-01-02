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
note: "2027-01-02: held for rework. Local 4c6efef7ac pairs the last pending key with its value. Removing and reinserting an equal String can lose its cache_version method when Hash copies it. A read for v2 then returns v1. Reproduced by the coordinator. Separate from CMN1 and AVC1."
passes:
  - {reviewer: opus, orb: TU-035PNGR6MJjx6EBWe60Vo1, head: "4c6efef7ac9cc343f06223aff379c598f485711f", date: 2027-01-02, verdict: approve, open: "Local code and text"}
  - {reviewer: neon, orb: TU-035PNGR6YO6AMCoeSHZgUy, head: "4c6efef7ac9cc343f06223aff379c598f485711f", date: 2027-01-02, verdict: approve, open: "Local code and text"}
  - {reviewer: astra, orb: TU-035PNYIgVuhGHIAUAgU8WK, head: "4c6efef7ac9cc343f06223aff379c598f485711f", date: 2027-01-02, verdict: changes, open: "Frozen then mutable extended String loses its version. Qualify the last-miss claim for skip_nil."}
---

# Keep a pending cache write with the record version that produced it

With cache versioning enabled, read a row twice and update only the first instance. On an empty cache,
`fetch_multi(current, old, &:title)` leaves `read(current)` returning the old title and `read(old)` missing.
The pending writes Hash retains the first equal key and replaces its value with the second result.
Memory, Memcached and both Redis configurations reproduce this on 8.1.4.1, main and the CMN1 branch.
