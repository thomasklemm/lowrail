# Encryption, conditional GET and logging: no fix to propose (2026-12-30)

We priced three areas of Rails main that the censuses never covered. **None of the three holds a fix of its own.**
Following the encryption costs led to one in the update path: Rails scans a record for changes twice per update to
set `updated_at`. Dropping the second scan ([UT1](../../bench/upstream/pr-queue/items/UT1.md)) saves 4–6% of the
instructions of Sure's bank import under both JITs, 1.6–1.9% of Campfire's message edit and 1.3–2.3% of Fizzy's
comment edit. In CPU time only the import's saving is resolved: 2–4% under the JITs when the stored snapshot is large.

**UT1 was rejected in review.** With a caller-supplied `updated_at` and a callback that switches the time zone, it stores another
time than main ([probe](../../bench/upstream/ut1/first_scan.rb)). It is a local branch. Nothing was posted, opened or pushed upstream. The numbers are instructions of the request
thread unless they say CPU time.

## Ranking

| | Lead | Share of a whole request | Reach | Outcome |
| --- | --- | --- | --- | --- |
| 1 | Second scan for changes in update timestamps | 0.3–6.0% of an updating request or job | Clear of the A/A in Sure, Campfire, Fizzy and Docuseal | Built and rejected: [UT1](../../bench/upstream/pr-queue/items/UT1.md) |
| 2 | SHA-256 in `Rack::ETag` through Ruby's digest instead of OpenSSL's | 2.6 ms against 0.4 ms for a 700 KB page, timed with other jobs running | Every app with `Rack::ETag` | Covered by rack/rack#2522, open, not ours |
| 3 | `fresh_when(relation)` asks for `MAX(updated_at)` twice | 4.9% of the 304, about 1.6% of the 200 | One Fizzy action | Not built: one app |
| 4 | SQL events built in event debug mode that no subscriber reads | 6.0% of Fizzy's card JSON, 3.9% of its board | Fizzy only, which turns debug mode on | Covered by rails/rails#58957, open |
| 5 | Encrypting and decrypting | Up to 1.3–1.7% of a page, 10% of one small form, 13–22% of a bank import | Docuseal, Sure | Not built: spread over many lines |
| 6 | A cipher built to read `iv_length` in deterministic encryption | 0.6 of 11–18 µs per deterministic encryption | Sure | Not built: below noise |

## UT1: an update looks for changes twice

`record_update_timestamps` runs before the `before_update` callbacks and again after them, so that a change made in a
callback also gets a fresh `updated_at` (rails/rails#47767, for issue 45389). That second pass is deliberate and
stays. Both passes started with `has_changes_to_save?`, which compares the attributes already read with their
originals. For JSON, encrypted and Action Text attributes the comparison deserializes the original again.

UT1 skips timestamp columns that are already changing first. After the callbacks `updated_at` usually is, so there is
nothing left to ask. [W2](ar-write-paths.md#w2-read-the-update-time-only-when-a-timestamp-is-written), merged in
November, removed the clock read from the same pass.

```diff
-      if @_touch_record && should_record_timestamps?
+      if @_touch_record
         current_time = nil

         timestamp_attributes_for_update_in_model.each do |column|
           next if will_save_change_to_attribute?(column)
+          break unless should_record_timestamps?
```

Both versions ran in one process, alternating. The A/A is the widest gap between three repeats of one version.

| Operation | Interpreter | A/A | YJIT | A/A | ZJIT | A/A |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sure, bank import, 30 rows into 30 stored | −3.26% | 0.18% | −3.77% | 0.09% | −3.87% | 0.03% |
| Sure, bank import, 30 rows into 180 stored | −4.54% | 0.12% | −5.95% | 0.21% | −5.77% | 0.37% |
| Sure, bank import, 180 rows into 180 stored | −3.46% | 0.08% | −5.05% | 0.17% | −5.09% | 0.29% |
| Sure, POST API transaction | −1.97% | 0.05% | | | | |
| Campfire, PATCH message | −1.60% | 0.34% | −1.57% | 0.64% | −1.86% | 0.14% |
| Fizzy, PATCH comment | −1.25% | 0.22% | −1.27% | 0.56% | −2.25% | 1.61% |
| Docuseal, PUT API template | −1.62% | 0.89% | −1.44% | 0.59% | | |
| Docuseal, PATCH webhook events | −0.82% | 0.30% | −0.73% | 0.60% | | |
| Sure, PATCH transaction | −0.45% | 0.10% | −0.30% | 0.15% | −0.37% | 0.07% |

A second process repeated the Sure import within 0.04 points and the PATCH within 0.07; under ZJIT the repeat of the
PATCH (−0.30%) is inside its A/A (0.54%). The import is Sure's own importer for three accounts with canned API answers.
It merges the rows into a snapshot stored in an encrypted JSON column, so its cost depends on what is already stored.
UT1 removes 3,900 of its 33,400 objects with 180 rows stored, 760 of 12,200 with 30. No effect was measured on updates in
Casa, Mastodon, Chatwoot and Lago, or on Redprints, whose A/A is 1.3–3.5%.

CPU time per operation, saving with its interval, 120 rounds:

| Operation | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: |
| Sure, 30 rows into 30 stored | 1.7% [−1.3, 3.8] | 0.6% [−0.5, 1.9] | 1.5% [0.5, 2.6] |
| Sure, 30 rows into 180 stored | 1.2% [−0.3, 2.9] | 3.0% [1.3, 3.9] | 3.9% [2.8, 4.5] |
| The same, an earlier run | 3.1% [1.8, 4.2] | 3.8% [1.7, 5.0] | 2.3% [1.1, 4.1] |
| Campfire, PATCH message | 0.2% [−2.1, 1.4] | 1.0% [−1.0, 2.4] | −0.2% [−1.4, 1.3] |

The A/A is up to 2.2% in the interpreter, 0.9% under YJIT and 1.3% under ZJIT. **Only the import into a large snapshot
is faster under both JITs in both runs.** Campfire's saving is too small for this method, and Fizzy's PATCH (20 rounds)
is unresolved too.

**Exactness.** A [differential](../../bench/upstream/ut1/diff.rb) of 1,920 updates gives the same attributes, saved
changes and SQL with binds on both versions: three tables, eight callbacks (among them restoring all attributes, only
the timestamp, or setting it), partial updates and `record_timestamps` on and off, ten operations, full and partial
selects. That holds in the interpreter, YJIT and ZJIT. It is sensitive: 88 lines change when the check is dropped, 135
when the second pass is. Active Record's
SQLite suite has 11,550 runs and no failures. Its five errors come from this machine, which lacks the `sqlite3`
command and the pg gem. The one accepted difference is that an override of the private `should_record_timestamps?`
is called less often. The later independent review found the time zone counterexample above.

### UT1 follow-up: comparing attributes again after callbacks (2027-01-02)

**Keep both timestamp checks and leave UT1 on hold.** On Rails [main](https://github.com/rails/rails/commit/5c688a301dc374936f143d706cebf3620df30ff6),
reusing the first comparison result lost a `before_update` edit in all six SQLite cases. `save!` returned true,
but the stored value, timestamp and lock version stayed unchanged. Reusing decoded values changed what a nested
`==` saw. Reusing plaintext hid a change of encryption context and skipped a key provider error.

For an encrypted JSON snapshot replaced with different data, `changed_from_assignment?` decodes the original
and returns true. A shortcut in `changed_in_place?` would miss that work entirely. The
[traces, probes and A/A runs](https://github.com/thomasklemm/lowrail-data/blob/3238518c1627521ad208d244dfb6ed779ae016ce/bench/upstream/ut1/comparisons-20270102.tar.xz)
measure the cost of a check on SQLite with synthetic inputs, not a saving in Sure. No new patch went to review.

## Encryption costs little where the apps use it

The census requests of Lago, Mastodon, Docuseal and Chatwoot decrypt nothing. Chatwoot's census copy has no encryption
keys, and most of its `encrypts` need them, so that zero says little. Sure decrypts three values on a page.
Shares of a whole operation, including parsing the decrypted JSON:

| Operation | Decrypted | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: | ---: |
| Docuseal, list of 5 webhooks | 5 | 1.71% | 1.62% | 1.65% |
| Docuseal, PATCH webhook events | 9, of which 6 in dirty checks | 9.57% | 10.07% | 10.22% |
| Sure, settings with 6 users | 15 | 1.27% | 1.19% | 1.24% |
| Sure, API transactions | 1, and 1 encrypted | 0.16% + 0.25% | 0.17% + 0.33% | 0.17% + 0.31% |
| Sure, bank import, 30 rows into 30 stored | 27, of which 9 in dirty checks | 9.92% | 15.74% | 15.52% |

The cipher is a fifth to a quarter of a decryption. The rest is JSON, Base64, the message object and its validated
headers, and no line reaches 1.6% of the Docuseal form. In the import most of the share is parsing and writing the
snapshot, which a plain JSON column pays too. Compressing and uncompressing it with zlib, 4% each under the JITs, is
encryption's own cost; `compress: false` turns it off. The part that repeats is the dirty check, where UT1 comes from.

Per call, on SQLite and without an app, in µs of CPU (two runs):

| Call | Columns | Interpreter | YJIT | ZJIT | Objects |
| --- | --- | ---: | ---: | ---: | ---: |
| `find`, read one column | plain | 60–64 | 17 | 14–15 | 48 |
| | encrypted | 77–87 | 23–25 | 22–24 | 78 |
| `find_by` on a deterministic column | plain | 60 | 17–18 | 14–16 | 53 |
| | encrypted | 94–102 | 33 | 32–34 | 81 |
| List 50 records, read 6 columns each | plain | 393–398 | 178–186 | 161–172 | 1,041 |
| | encrypted | 3,567–3,642 | 1,999–2,054 | 1,882–2,050 | 10,291 |
| Read 6 columns, update another | plain | 398–402 | 114–119 | 95–105 | 255 |
| | encrypted | 961–989 | 383–401 | 365–386 | 1,204 |

One encrypted read adds 30 objects and 7–8 µs under YJIT. The earlier probe's 30 objects are confirmed; its 21 µs are
the interpreter's price (18–23 µs), not YJIT's. A list with several encrypted columns is the expensive case, 6 µs per
value under the JITs, and no measured app has such a page.

We stayed clear of key providers (rails/rails#57436).

## A 304 saves work only where the app asks for it

| Requests | 200 to 304, interpreter | JITs |
| --- | ---: | ---: |
| Fizzy, six pages with `fresh_when` | −67% to −84% | −65% to −68% (two pages) |
| Sure, sparkline with `stale?` | −74% | −78%, −77% |
| rubygems.org, versions APIs with `stale?` | −54%, −67% | −46%, −59% (YJIT) |
| Campfire, avatar with `stale?` | −5.6%, A/A 20% | −5.0%, −4.8% |
| Mastodon, Lago, Sure and rubygems.org APIs with only `Rack::ETag` | 0 to −0.3%, one inside a 4% A/A | 0 to −0.4% |

**With only `Rack::ETag`, a 304 costs as much as the 200.** It saves the transfer, by design: the digest needs the
finished body. Mastodon's webfinger, the smallest response, saves 4.0% (A/A 2.0%), and 5.9% under YJIT (A/A 11%).

**Most HTML pages can't answer 304 at all.** Casa's and Sure's pages carry a CSRF token masked anew for every
response, and Mastodon's, rubygems.org's and some of Fizzy's a CSP nonce. The body differs each time, so `Rack::ETag`
hashes it for nothing. Both are deliberate protections.

**What runs before a 304 with `fresh_when` is mostly the app's own work.** In Fizzy's menu the ETag is 34% of the 304:
one query for each of five relations. Computing the digest is under 1%, the template digest 0.3%. `fresh_when(relation)`
runs `MAX(updated_at)` for Last-Modified and then `COUNT(*), MAX(updated_at)` for the ETag. Issue 43125 described that
and was closed as stale in 2021. Only one action in the corpus passes a relation this way.

Two costs belong to the apps, not to Rails:

* rubygems.org's `/info/GEM` calls `stale?` and then replaces the ETag with an MD5 of the body. The client sends the MD5
  back, `stale?` never matches, and the 304 costs as much as the 200.
* Campfire's page cache skips requests with `If-None-Match`. A cached page costs 17M instructions, its 304 costs 84M.

## Logging costs larger apps less than the earlier 4.7%

At `:info` most requests execute 0.1–0.6M more instructions in the interpreter, whatever their size, so larger requests
pay a smaller share. Writes that enqueue or broadcast pay more: about 1M in Campfire, 1–2M in Fizzy, 1–3M in Chatwoot. Medians over an app's requests, `:info` to no logging:

| App | Logger | Interpreter | YJIT | ZJIT |
| --- | --- | ---: | ---: | ---: |
| Campfire | Rails | 2.0% | 2.3% | 2.3% |
| Fizzy | Rails, event debug mode on | 1.5% | 1.9% | 3.6% and 2.0% (two requests) |
| Chatwoot | Rails | 1.0% | | |
| Sure | Rails | 0.7% | 1.3% (three API requests) | 1.2% (three API requests) |
| Docuseal | lograge | 0.6% | | |
| rubygems.org | semantic_logger | 0.4% | 0.4% | |
| Lobsters | lograge | 0.4% | | |
| Mastodon | lograge | 0.2% | 0.2% | |
| Casa | lograge | 0.2% | 0.1% | 0.3% |

The median A/A per cell is 0.04–0.8%, and 1.6% for Fizzy under ZJIT. The values for lograge and semantic_logger are
close to it. Small jobs pay the most: up to 9% in Campfire, Fizzy and rubygems.org, and 24% of Chatwoot's
2M-instruction broadcast job, whose arguments are logged. Lago's requests have an A/A of 7–8%, so they have no result;
its event job pays 3.5% (A/A 0.4%).

**CPU time resolves only Campfire:** a median 4.2% in the interpreter, 4.2% under YJIT and 4.6% under ZJIT over four
requests, with A/A medians of 0.6%, 0.6% and 1.4%. Every request's interval excludes 0 under both JITs, two of four in
the interpreter. In Sure, Fizzy, Chatwoot, Mastodon and Lago medians run from −0.7% to 4.3%, and all but four intervals include
0. One of the four has the wrong sign (Chatwoot's conversation under ZJIT, −2.6% [−6.6, −0.3]), so these windows
can't rank the larger apps by time.

In Campfire's sidebar under YJIT, structured events and the lines they produce are 2.1% of the request, and no line
stands out. The parts with a known fix have open PRs: the "Started" line (rails/rails#58889, #49245), events nobody
reads (#58957) and job arguments (#59927). The [request floor](rails-request-floor-2026-11-30.md) lists the rest.

lograge before 0.16.0 leaves Rails main's own lines in place, so an app that upgrades Rails first logs both.

## How it was measured

Rails main `71e53a6a1e`, Ruby 4.1.0, census copies on this orb (8 vCPU Xeon 2.60 GHz). Chatwoot can't boot on that
Rails and ran on `8b77cc819b` with Ruby 4.0.10.

* [`run.rb`](../../bench/upstream/uncovered_areas/run.rb) `counts` alternates both arms in one process under
  Callgrind, three windows of ten requests each, GC off in the windows. The heap is really fixed:
  `RUBY_GC_HEAP_INIT_BYTES=67108864` cut a test's collections from 33 to 1, while `RUBY_GC_HEAP_0_INIT_SLOTS` left 33.
* `wall` does the same with the thread's CPU time on one pinned core, with nothing else running.
* `profile` gives the shares, from the census 8 sampler.
* [`summary.rb`](../../bench/upstream/uncovered_areas/summary.rb) prints every operation with its A/A.
* Under the JITs, warm-up stops after eight rounds even if code is still being compiled. `summary.rb` shows how much
  was compiled in the measured windows.

Raw runs: [uncovered-20261230.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/3e858a3c3f0087be2fd95e0391f3947ba8954019/bench/upstream/uncovered_areas/uncovered-20261230.tar.xz).
Its README names the superseded import runs it keeps. The per-call prices come from
[`encryption_prices.rb`](../../bench/upstream/uncovered_areas/encryption_prices.rb).

## What is missing

* The `write(2)` to a real log file or pipe: logs went to `/dev/null`. semantic_logger formats and writes on another
  thread, which isn't counted.
* Instruction counts for logging in Chatwoot, Docuseal and Lobsters under the JITs, in Mastodon and rubygems.org under
  ZJIT, and in Lago at all. Those runs did not finish or were too noisy; some ran out of memory under Valgrind.
* CPU time of logging in Chatwoot, Mastodon and Lago in the interpreter, and in Casa, Docuseal, Lobsters and
  rubygems.org in any mode.
* Chatwoot's encrypted columns with keys configured.
* Garbage collection caused by the extra objects, because GC is off in the windows.
* The bank import uses canned API answers and snapshot sizes we chose; what real Sure accounts store is unknown.
