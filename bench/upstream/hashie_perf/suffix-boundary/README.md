# hashie: a `_` suffix read from the last byte of a character (HM6, held 2026-11-30)

Follow-up to the [review of pull request 671](../review-671/README.md), which merged before the review went out. The
coordinator asked for a small fix pull request, with one condition: the variant has to be exact and green under all
three of hashie's Perf jobs, settled against A/A reruns; otherwise stop and report.

**Result: the fix is exact, and no variant passed all three Perf jobs. Nothing is opened.** The candidate
(`ascii_only? || end_with?`) is green under the interpreter and YJIT in three attempts of three and red under ZJIT in
two of three. Queue item [HM6](../../pr-queue/items/HM6.md) is held for Thomas's call.

## The bug

Since 671 (`32fdb4f25f` on master) `_method_name_and_suffix` and `_method_suffix` find the suffix from the name's last
byte. In Shift_JIS, Big5 and GBK the second byte of a two-byte character can be 0x5F, the byte of `_`. A name ending
in such a character is read as a key with the `_` suffix:

```ruby
mash = Hashie::Mash.new('得'.encode('Windows-31J') => 'key')
name = '得点'.encode('Windows-31J') # 点 is the bytes 93 5F
mash.respond_to?(name) # master: true,  before 671 and with the fix: false
mash.public_send(name) # master: "key", before 671 and with the fix: nil
```

Run on Ruby 4.0.10 against the commit before 671 (`91e2601`), master and the candidate; the longer
[repro](../review-671/probes/repro.rb) also covers StrictKeyAccess (master returns a Mash where `KeyError` was raised),
Big5 and GBK.

Only 0x5F is affected: `?`, `!` and `=` are below 0x40, and no trail byte of the 90 ASCII-compatible encodings Ruby
knows is below 0x40 (enumerated in the review).

**Release check (2026-11-30):** no release has 671. The latest gem is 6.0.0 (2026-11-11); master is the unreleased
6.1.0 (`lib/hashie/version.rb`). No hashie pull request is open; the latest number is 673.

## The candidate

Head `83aa1ae250fe022160782753197f053b39a7139f` on master `32fdb4f25f`, fork branch
`thomasklemm/mash-suffix-boundary` ([variants/fix.patch](variants/fix.patch)): both helpers keep the table lookup and
add `suffix && (name.ascii_only? || name.end_with?(suffix))`. It comes with a Windows-31J spec that fails on master
("expected false, got true"), a corrected comment above `SUFFIXES_BY_BYTE`, a Fixed CHANGELOG line as 674 and `gbk` in
`.spellcheck.txt`. Spare heads that differ only in the number: 675 `5717557285`, 676 `ddfe16df1a`.

* Suite on Ruby 4.0.10: 1,095 examples, 0 failures; rubocop clean.
* Fork CI run 46371762826: Ruby 3.0 to 4.0, JRuby, lint and docs passed.

## Exactness: differential against the commit before 671

[sweep.rb](../review-671/probes/sweep.rb) calls the two helpers and the public paths that use them (`respond_to?`,
`send` with and without an argument, a defined accessor, StrictKeyAccess, KeepOriginalKeys) for names in 94 encodings:
5.77M rows per Ruby, 5.63M on JRuby. [classify.py](../review-671/probes/classify.py) compares a head's rows with the
base's; the summaries are in [out/sweep/](out/sweep/).

| Head against the commit before 671 | Ruby 3.0.7, 3.4.7, 4.0.10, master | JRuby 10.1.3.0 |
|---|---|---|
| master | 14,962 to 14,980 rows differ, all in the 13 Shift_JIS, Big5 and GBK encodings | 1,600 rows in the same 13 |
| candidate (`sb`) | 0 rows outside UTF-16/32 | 0 rows outside UTF-16/32 |
| variant d (`sbd`) | 0 rows outside UTF-16/32 | 0 rows outside UTF-16/32 |
| variant e (`sbe`) | 0 rows outside UTF-16/32 | 0 rows outside UTF-16/32 |

UTF-16 and UTF-32 names differ under every head and are not a finding: they are not ASCII-compatible, the old
`end_with?('?', …)` raised `Encoding::CompatibilityError` for them, and no method name has such an encoding. Variants f
and g were not swept; only the repro was run on them (Ruby 4.0.10).

## Duel: no variant is green under all three jobs

hashie's own Perf workflow on the fork, Ruby 4.0.10, CPU limit 1.05, each variant as a pull request against a copy of
master (`ctest/sb-base`). The A/A probe (a comment-only change) was green in all nine jobs, so the red jobs are the
change and not the runners. Jobs per attempt:

| Variant | Check added after the table lookup | Interpreter | YJIT | ZJIT |
|---|---|---|---|---|
| A/A | none | green ×3 | green ×3 | green ×3 |
| `fix` (the candidate) | `ascii_only? \|\| end_with?` | green ×3 | green ×3 | red, red, green |
| `d` | `suffix != '_' \|\| end_with?` | green ×3 | red ×3 | green, red, green |
| `e` | `suffix != '_' \|\| ascii_only? \|\| end_with?` | green ×3 | green, green, red | red, red, green |
| `f` | `!suffix.equal?(UNDERSCORE) \|\| ascii_only? \|\| end_with?` | green ×2 | red ×2 | red, green |
| `g` | `byte != UNDERSCORE_BYTE \|\| ascii_only? \|\| end_with?` | green ×2 | red ×2 | red, green |

The candidate's first CPU ratio to master per attempt ([duel/summary.md](duel/summary.md) has every variant):

| Benchmark | Interpreter | YJIT | ZJIT | ZJIT A/A |
|---|---|---|---|---|
| Mash: respond_to? a key, a suffix and a missing name | 1.030, 1.037, 1.038 | 1.051, 1.050, 1.053 (unsettled) | **1.071, 1.065** (slower), 1.044 (unsettled) | 1.042, 1.008, 1.012 |
| Mash: read keys with suffixes | 1.023, 1.024, 1.022 | 1.040, 1.030, 1.039 | 1.021, 1.020, 1.038 | 1.010, 0.996, 1.001 |
| Mash: write new keys as methods | 1.019, 1.024, 1.025 | 1.023, 1.025, 1.032 | 1.012, 1.014, 1.016 | 0.986, 0.994, 0.998 |
| Mash: overwrite a key as a method | 1.013, 1.019, 1.017 | 1.027, 1.021, 1.025 | 1.024, 1.021, 1.032 | 1.007, 1.000, 0.996 |
| Mash.new: a nested JSON response | 1.007, 1.007, 1.007 | 1.000, 1.010, 1.006 | 1.003, 1.000, 0.997 | 0.993, 0.995, 1.003 |

What this shows:

* The boundary check costs 1 to 5% on the four benchmarks that call a suffixed or missing method, under every
  engine. These bodies take 0.5 to 3 µs, so the check is 10 to 100 ns per call. `Mash.new` is unchanged.
* The one benchmark that decides the job is `respond_to?`. Under YJIT it sits on the limit (unsettled three times,
  which does not fail the job). Under ZJIT it crossed the limit twice (intervals [1.062, 1.081] and [1.054, 1.077]).
  The same benchmark read 1.042 in one of three ZJIT A/A attempts, so part of that is the benchmark's own spread
  under ZJIT.
* Restricting the check to `_` (d, e, f, g) did not help: the extra comparison costs as much as `ascii_only?`, and
  under YJIT more (suffix reads 1.07 to 1.10 for d, f and g).
* Against the commit before 671 the candidate is still faster: on 2026-11-29 Duel of 671 with the same check (`671c`)
  against its base read medians of 0.865, 0.813 and 0.886 on "read keys with suffixes" (interpreter, YJIT, ZJIT;
  [review-671](../review-671/README.md)).

Runs: aa 46371759816, fix 46371763347, d 46372630748, e 46372635707, g 46373441524, f 46373445604. Per attempt and
job: `duel/JIT/NAME-RUN-aN.summary.txt` and `.json`; the job logs are in [duel/logs.tar.gz](duel/logs.tar.gz).
Table: `python3 -I probes/duel_summary.py duel`.

## Held, and what would unblock it

Held by the coordinator's rule (no variant passes ZJIT cleanly). Not sent to thermos-sol or Astra; nothing is opened
or posted on hashie. The choices for Thomas:

1. **Open the candidate as it is** and say in the body that the ZJIT job may fail on `respond_to?` by 4 to 7%. It
   fixes wrong answers in an unreleased change, and the net against the commit before 671 stays a gain. dblock sees a red Perf job on
   a bugfix.
2. **Try cheaper guards first**, one more Duel round each. Not tried, so no claim that they are cheaper: a check on
   `name.encoding` instead of `ascii_only?`; or keeping `end_with?(*ALLOWED_SUFFIXES)` as the test and using the
   table only to pick the suffix, which gives back part of 671's gain.
3. **Report it as an issue** with the repro and leave the fix to dblock.

All heads are in [candidates.bundle](candidates.bundle) (`held/HM6`, `held/HM6-675`, `held/HM6-676`, and the variants
`held/HM6-d` to `-g`), the lib diffs in [variants/](variants/). The fork's probe pull requests 49 to 54 are closed and
their `ctest/sb-*` branches deleted; the candidate branch stays on the fork until Thomas decides.
