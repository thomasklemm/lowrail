---
id: CIG1
repo: rails/rails
kind: fix
area: "CI flakiness (Active Support ContinuousIntegrationTest)"
reviewer: yahonda
branch: parallel-group-tests
head: "2aae6a48c1b9ac977e52ae000ca061cbbb9e2743"
base: main
built_on: "5a38d9417ec251b1d9af6f01de88e0cb7193674d"
introduced_by: 56774
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [docs/upstream/rails-ci-flakiness.md]
impact: "The timing test turned two builds red (140197, and 140350 on main). The temporary-file test was never seen failing on Buildkite; it fails locally when another process runs the same tests. Tests only."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; no CHANGELOG for test changes"
ci: {head: "2aae6a48c1b9ac977e52ae000ca061cbbb9e2743", ran: ["the file on Ruby 4.1.0: 42 runs, no failures", "rubocop on the changed file"], skipped: ["the other Ruby versions of the CI matrix"]}
state: merged
pr: 61204
note: "2026-12-30: found by the second flaky-test survey. Eight processes running the parallel group tests at once: 59 of 60 runs fail before, 0 of 60 after. With both cleanups removed, or the steps run in sequence, the new tests fail. The progress thread sleeps in steps of 0.1 s, so an idle run takes 0.30 s of the old 0.35 s limit and 0.60 s of the new 1 s limit (8 runs each): the room for a slow machine grows from 0.05 to 0.4 s, and CI missed the old limit by 0.003 s at most. Both reviewers first asked for steps that wait for each other; kept the time limit because that needs more code than two rare failures justify."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #56774"], hits: ["references #56774: rails/rails#58463 (PR, open, carldaws): Only generate the CI checks group when it has steps"]}
passes:
  - {reviewer: astra, orb: TU-035NdARfzdRcAdnxJz749Y, head: "2aae6a48c1b9ac977e52ae000ca061cbbb9e2743", date: 2026-12-30, verdict: approve, open: "first asked for a rendezvous instead of a time limit and for no Dir.tmpdir stub; accepted both after our reasons, partly on a wrong margin we gave (see note), and since tests run in forked processes"}
  - {reviewer: neon, orb: TU-035NdAW1okATdJSOJI3mOp, head: "2aae6a48c1b9ac977e52ae000ca061cbbb9e2743", date: 2026-12-30, verdict: changes, open: "wants the two steps to wait for each other instead of a time limit; not taken, see note. The Dir.tmpdir stub is unsafe only when tests run in threads, which Rails does where fork is missing"}
  - {reviewer: thomas, head: "2aae6a48c1b9ac977e52ae000ca061cbbb9e2743", date: 2026-12-30, verdict: approve, open: "told us to follow our recommendation, which was to open it; was told that Neon wants steps that wait for each other and that we recommend keeping the time limit"}
---

# Fix flaky parallel group tests in `ContinuousIntegrationTest`

"parallel group timing" runs two steps of 0.2 seconds and allows 0.35 seconds. [CI needed 0.351 seconds](https://buildkite.com/rails/rails/builds/140350). Steps that run one after the other take at least the sum of their sleeps, so this allows anything below that, and sleeps longer to leave room for slow machines.

"parallel group cleans up temp files on completion" compares the `ci-*.log` files in the shared temporary directory before and after the group, so it fails when another test process runs a parallel group at the same time. It now has its own temporary directory.

## For Thomas

What breaks: One test allows a slow machine too little time. Another counts temporary files in a folder that all test processes share.

What changes: The first gets more room and still notices when steps don't run at the same time. The second gets its own folder.
