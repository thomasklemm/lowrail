# What to fix next, 2026-12-30

Wrong behaviour is worth fixing when private apps can plausibly hit it, even without a known public app (Thomas,
2026-12-30). By that measure these go first: [RLC1](../../bench/upstream/pr-queue/items/RLC1.md) (apps with flipflop
don't boot), [TCB1](../../bench/upstream/pr-queue/items/TCB1.md) (a tag builder escapes its block's HTML),
[FRJ1](../../bench/upstream/pr-queue/items/FRJ1.md) (`from_json` skips a model's own `attributes=`),
[CIR1](../../bench/upstream/pr-queue/items/CIR1.md) (a route name taken by Rails) and, after a rework, CMN1.

CMN1 is wider than the audit found: on Redis, main reruns the block for two objects with the same cache key without
any local cache. CRM1 is not worth a PR: single raw reads share their string with the local cache on 8.1 too. The
last two rows are investigations for Thomas only.

| Priority | Reproduction and effect | Effort and risk |
|---|---|---|
| 1. [CMN1](../../bench/upstream/pr-queue/items/CMN1.md) | Warm `fetch_multi("city", :city)` replaces 42 with the miss result on main. The fork keeps both hits as on 8.1. | Small, built. Moderate risk: Redis copies keys to handle reused buffers. No app caller confirmed. |
| 2. [CRM1](../../bench/upstream/pr-queue/items/CRM1.md) | Editing a cold raw multi hit changes the next local read from `7` to `7x`. The fork isolates the result. | One line, built. Low risk: copies each raw local hit, including warm hits that already shared on 8.1. |
| 3. [Refinement during argument setup](../../bench/upstream/cme1/refine_to_hash.rb) | Ruby 4.1.0 segfaults in all three modes. The [CME1 experiments](../../bench/upstream/cme1/README.md) distinguish changing a live entry from freeing it. | Large, high risk: VM dispatch. Check current master and Redmine before designing a fix. No app caller known. |
| 4. [YJIT writer conversion](../../bench/upstream/cme1/yjit_side.rb) | With `--yjit --yjit-call-threshold=1`, a writer receives the object instead of `{a: 1}`. Interpreter and ZJIT convert it. | Medium, moderate risk: isolate the specialized writer path. The missing unused-block warning is separate. |

Ruby 4.1.0 `149c31e378`, Rails `8fee28d` and `5f783ccc` (same cache code), release control 8.1.4.1.
Each fork passed the cache suite with a focused bundle. Both probes also passed with the fixes combined.
No fresh timing claims. The [November inventory](lead-sweep-2026-11-27.md) retains the original measurements
and rejection history. This audit retested likely correctness leads, not every historical benchmark or platform.

## What changed the decision

- [Array#index_with](rails-issue-fixes.md): #59557 closed. The wrong keys still reproduce with both subclass
  and singleton `each`. The old patch misses the latter; deleting the specialization reverses #59203.
- [Query building](query-building.md): #59212 and MB1 merged. Count **bare** association predicates separately
  before pricing them. The previous totals include scoped calls. EJD1 still loses IDs on reentry and ELM1 can
  reuse a stale `false` and issue invalid SQL. #60540 changed CKS1's cookie-options premise by copying options.
- Both [Accept parser](rails-82-leads-2026-11-27.md) PRs (#60387 and #60420), the GC change (ruby/ruby#17251)
  and the polymorphic dispatch change (#20877) remain open. No independent implementation justified.
- [LGS1](../../bench/upstream/pr-queue/items/LGS1.md): a message block can lower the log level and keep the
  backtrace. [SSQ1](../../bench/upstream/pr-queue/items/SSQ1.md) can leave a transaction aborted;
  [UT1](uncovered-areas-2026-12-30.md) changes the stored timestamp. All three leave the shortlist.
- [Ruby 4.1 gem inventory](ruby-4.1-gems-2026-12.md): Mobility still fails without `tsort` and loads with it.
  Rails already supplies it. Discourse's ERB patch still emits invalid UTF-8 on main but its bundle pins 8.1.4.1.
  These are dependency-specific, not fixes for a broken supported Rails app. RT1 landed on trunk and sqlite3-ruby
  #799 supersedes DRV7. No Windows or native RatatuiRuby verification here.
- [Hashie](../../bench/upstream/hashie_perf/round2): HM3 still converts a positional Hash to keywords, HM4 still
  raises `Ractor::IsolationError` and changes warnings. i18n#772 now touches both C2 and C3.

## Earlier performance decisions

| Lead | Reason |
|---|---|
| NK2 | covered by sparklemotion/nokogiri#3843 |
| ACP1 | Ruby 4.1.0 has the ZJIT fix (ruby/ruby#18616); 0.44% of one job is left, interpreter only |
| PM1 | `QueryIntent` now sets 34 instance variables, so moving two out no longer gets it into the smaller slot |
| `index_with` | a plain `each` is slower in the interpreter for 3 to 8 keys; look again when Rails requires Ruby 4.1 |
| JSON escape | `tr!` is still fastest or close to it on 4.1 |
| PM2, T2, TO1 | rails/rails#57999 is closed, so nothing overlaps now, but the gains are too small or not exact |
| RF6 | no longer blocked, but at most 0.30% on average, and only with logging on |
| ZSV1 | merged as ruby/ruby#20169 |

## Other performance work stays off the shortlist

- **Too small or only in rare paths:** IES1, MEC1, MK1, DV1, PT1, LIAH1, CRSI1, ZSD1, PCC1.
- **Not exact or a loss elsewhere:** CB1, PI3, FH2, LBL1, AMD1, TE1, PM1b, TH1, ZGV1, SSQ2.
- **Gain only under YJIT, or none end to end:** YIB1, PGQ1.
- **Repository policy or no maintainer:** MATR1, PUMA1, UA1.

TWZ1 is a DST optimization with a specific hold from Thomas. The old PR cap no longer applies.
