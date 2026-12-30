---
id: DRV7
repo: sparklemotion/sqlite3-ruby
fork: thomasklemm/sqlite3-ruby
kind: fix
area: Windows CI, Ractor exit
reviewer:
branch:
head:
base: main
built_on: "ab955107e4536fcbd5841a8d9058eeeffe474c8a"
depends_on: []
evidence: [bench/upstream/drv7]
impact: "The Windows Ruby 4.0 job timed out on main and DRV2. The child also hangs without Open3 or pipe readers."
rank: 40
risky: false
state: superseded
pr:
note: "The child really hung; sqlite3-ruby#799 merged Dec 22, skipping affected tests on Windows below Ruby 4.1 and covering 4.1 on Windows upstream. Linux child passed here; no local Windows check."
ownership: {date: 2026-12-19, checked: ["Ractor issues and PRs, test name, open PR files, blame"], hits: ["749 introduced the test at 229cc8d", "299 tracks Ractor support", "771 concerns SQLite VFS sleeps, not Kernel#sleep in a trace block"]}
passes: []
---

# Windows Ractor exit timeout

[Reproduction and controls](../../drv7/README.md). No test branch built.
