---
id: CVW1
repo: rails/rails
kind: fix
area: Active Support fetch_multi pending writes
base: main
thread: T-01a2c7cc-c9e2-74e0-b878-a709c840b33e
state: held
evidence: [bench/upstream/cmn1/versions.rb, bench/upstream/forgotten-places-1230/routing-cache-20270102.tar.xz]
impact: "Two instances of the same row can leave old content cached under the current version. Reproduced with an empty cache on 8.1.4.1 and main."
note: "2027-01-02: reject both local patches. 4c6efef7ac loses cache_version on a copied String. 2c51e45ff9 keeps the mutable key live: changing it in the next block overwrites an unrelated entry. Earlier normalization bypasses write_multi overrides. See later.rb and touch.rb."
passes:
  - {reviewer: opus, orb: TU-035PNGR6MJjx6EBWe60Vo1, head: "4c6efef7ac9cc343f06223aff379c598f485711f", date: 2027-01-02, verdict: approve, open: "Local code and text"}
  - {reviewer: neon, orb: TU-035PNGR6YO6AMCoeSHZgUy, head: "4c6efef7ac9cc343f06223aff379c598f485711f", date: 2027-01-02, verdict: approve, open: "Local code and text"}
  - {reviewer: astra, orb: TU-035PNYIgVuhGHIAUAgU8WK, head: "4c6efef7ac9cc343f06223aff379c598f485711f", date: 2027-01-02, verdict: changes, open: "Frozen then mutable extended String loses its version. Qualify the last-miss claim for skip_nil."}
  - {reviewer: opus, orb: TU-035PNGR6MJjx6EBWe60Vo1, head: "2c51e45ff9647d7410840bca8a20df4dc6ac6f45", date: 2027-01-02, verdict: changes, open: "A later yield can change a pending write."}
  - {reviewer: neon, orb: TU-035PNGR6YO6AMCoeSHZgUy, head: "2c51e45ff9647d7410840bca8a20df4dc6ac6f45", date: 2027-01-02, verdict: changes, open: "Pending writes remain mutable across yields."}
---

# Keep a pending cache write with the record version that produced it

With cache versioning enabled, read a row twice and update only the first instance. On an empty cache,
`fetch_multi(current, old, &:title)` leaves `read(current)` returning the old title and `read(old)` missing.
The pending writes Hash retains the first equal key and replaces its value with the second result.
Memory, Memcached and both Redis configurations reproduce this on 8.1.4.1, main and the CMN1 branch.
