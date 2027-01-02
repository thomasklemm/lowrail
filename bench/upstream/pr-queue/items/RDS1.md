---
id: RDS1
repo: rails/rails
kind: fix
area: Action Controller redirect status
thread: T-01a2d64d-638c-739b-8b97-a6836092e721
base: main
state: held
impact: "On main and 8.1.4.1, reusing a redirect destination loses its 303 status and a frozen destination raises."
evidence: [bench/upstream/forgotten-places-1230/rds1-20270102.tar.xz]
note: "2027-01-02: local only. Check ownership and retest on current main before opening. Independent of FP5 and URL1."
passes:
  - {reviewer: opus, orb: TU-035PPyabIs4MXYsuAFddu9, head: "80606286c10308ab84b7f6ec07e68a1840e92d62", date: 2027-01-02, verdict: approve, open: "Code, tests, commit message and body"}
  - {reviewer: astra, orb: TU-035PPyac57Ze3FY8KegRXL, head: "80606286c10308ab84b7f6ec07e68a1840e92d62", date: 2027-01-02, verdict: approve, open: "Code, tests, commit message and body"}
  - {reviewer: neon, orb: TU-035PPyabn549clNTzM1POv, head: "80606286c10308ab84b7f6ec07e68a1840e92d62", date: 2027-01-02, verdict: approve, open: "Frozen destination test added and approved with code and texts"}
---

# Preserve the status in a redirect destination

On main and 8.1.4.1, calling `redirect_to TARGET` in two requests with `TARGET = { action: "show", id: 1, status: :see_other }` returns 303 and then 302. Freezing the hash raises `FrozenError` on the first request.

Extract `:status` from a mutable copy of the destination and use that copy to build the URL. Both requests return 303 without adding `status` to the query. A custom hash with `:status` must support `clone(freeze: false)`. This does not change how Rails extracts flash messages or host permission from the second argument.
