# How Lowrail finds and measures upstream changes

Lowrail runs real open-source Rails apps on Rails main, finds work that the framework does on every request and
that it could avoid, and proposes the smallest exact change upstream. This page explains how candidates are chosen,
what is measured before a PR is opened, and what the merged changes add up to.

## 1. Find: an allocation census of real apps

[`script/census`](census.md) moves about 20 open-source apps onto one pinned Rails main commit and runs their request,
job and mailer workloads: 251 workloads in [census 7](rails-main-census-7.md), on SQLite, PostgreSQL and MySQL, in the
interpreter and under YJIT. The apps include Mastodon, Discourse, Lobsters, Chatwoot, Sure, Fizzy, Campfire, Writebook,
Loomio and CASA. We apply compatibility patches where an app needs them to run on Rails main.

For every workload the census counts the objects allocated per source line. Allocation counts vary less than wall time
in these runs. Every round measures the same code twice (an A/A pair) to show how much they vary.

Lines are grouped by how many apps reach them, then ranked in each group by mean objects per workload. A line that every
app runs on every request ranks above a large saving in one app. Before anything is built, open and closed PRs that
touch the line are searched, so known work is not duplicated.

## 2. Build: the smallest exact change

A candidate should behave as before for every supported caller, not only for the apps measured, and the PR describes any
known difference. We check the same calls on user objects, in the same order, with subclasses, frozen and mutated
arguments, exceptions and overridden methods covered. Each candidate is checked against the original by a differential
harness, plus the framework's own test suites with `RAILS_STRICT_WARNINGS=1`. A second AI model reviews every change,
and Thomas decides what is opened.

A change that makes the code noticeably harder to read is shrunk or dropped, even when it is exact and saves work.

## 3. Price: per call, per benchmark, per app

We choose the measurements that fit the change, always against the same commit without it, and measure that commit
twice (A/A) to know the noise floor:

* **Per call:** objects, Callgrind instructions with GC disabled, or elapsed time, on Ruby 4.1.0 (interpreter and YJIT)
  and Ruby master (ZJIT). Numbers measured before 2026-12-25 name an older Ruby. Wall time on shared machines is noisier than these effects, so instruction counts carry the
  comparison.
* **ruby-bench:** railsbench, lobsters and shipit, to place the change in a whole benchmark. Most single changes
  are within noise there; those results stay in the measurement record.
* **The census again:** how many workloads move, and by how much.

A candidate whose CPU gain stays within the A/A and that adds code is not opened.

## 4. What the merged changes add up to

Single changes are small by design, so we also measure them together: Rails main against the same commit with our
merged PRs reverted. The latest round (2026-11-27) reverted 78 of the 85 Rails PRs merged by then
([combined effect](combined-effect.md#round-4-every-merged-pr-on-rails-main-2026-11-27)):

* **Allocations:** 6.60% fewer interpreted and 6.53% fewer with YJIT on Ruby 4.0.10, over 105 workloads in eleven
  apps (A/A within 0.03%); 7.08% interpreted and 6.99% with ZJIT on Ruby master, over 79 workloads in eight apps.
* **Interpreted instructions per ruby-bench iteration:** 0.92% fewer on lobsters, 2.88% on railsbench and 9.52% on
  shipit (A/A within 0.10%).

These are allocation and instruction savings; no request speedup is claimed. In the first round, with 11 PRs, wall
time on railsbench and lobsters was a tie within the A/A.

## What Lowrail does not do

* Claim speed from allocation counts.
* Change Rails only to suit one JIT: ZJIT findings go to the [ZJIT tracker](https://github.com/Shopify/ruby/issues)
  instead.
* Hide what was not changed: rejected candidates and the reasons are recorded next to the accepted ones
  ([contributions](contributions.md)).
