# OO1 round 2: Thomas's override, variant search and per-call numbers (2026-11-30)

Thomas overrode the drop recorded in [../README.md](../README.md): OO1 goes ahead on its per-call win, and the body
claims only per-call numbers and how often the reads happen, with no request-level claim. He looks at it before
anything opens; nothing is opened from here.

Rails main `eeab6b0037` against the branch `0fca3eae99` (rebased; the tree is the same as `a804b8a707`, which the
runs below measured; only the commit message changed). a1.xxlarge orb, Intel(R) Xeon(R) Processor @ 2.60GHz
(model 106, 8 cores / 16 threads). Ruby 4.0.10 is one release build with YJIT and ZJIT at its revision `a704b7cd95`
([`../build_4010_zjit.sh`](../build_4010_zjit.sh); mise's 4.0.10 has no ZJIT), master `0d399335b7` for reference.

## Read paths and variants

Every Rails read of an `OrderedOptions` or `InheritableOptions` ends in `Hash#[]` on its own level and, on a miss,
in the default proc's `@parent._get(k)` on each level above:

* `config[:key]`: `OrderedOptions#[]` (`to_sym`, `super`). The controller readers that
  `AbstractController::Config.generate_accessors` builds (CSRF settings, `request_forgery_protection.rb`) and the
  controller logger (`abstract_controller/logger.rb`, amatsuda's ff3a2225d5) read this way.
* `config.key`: `method_missing` (two `end_with?` checks, then `self[method]`). View helpers read `asset_host` and
  `relative_url_root` this way (`asset_url_helper.rb:212`, `:284`), on the view's copy of the controller's config.
* `respond_to_missing?` returns `true` and costs nothing to improve; `Configurable`'s compiled readers call `_get`
  as an FCALL and never paid the protected check.
* Nested options (`config.x.foo`, `Rails.application.config.*`) are plain `OrderedOptions` without a parent: no
  protected call, so the change doesn't touch them (`base.asset_host` below).

Variants on the shared code ([`explore.rb`](explore.rb), [`explore.sh`](explore.sh); Callgrind Ir per read, Ruby
4.0.10, no JIT [`explore-interp.txt`](explore-interp.txt) / YJIT [`explore-yjit.txt`](explore-yjit.txt)). v0 main,
v1 `_get` public, v2 v1 plus `method_missing` reading with `_get(method)` (skips `to_sym` and a dispatch), v3
`method_missing` testing the read case first with one `end_with?("=", "!")`:

| Read | v0 | v1 | v2 | v3 |
| --- | --- | --- | --- | --- |
| view copy `.asset_host` (4 levels) | 9,368 / 6,799 | 8,410 / 6,601 | 8,358 / 7,018 | 8,547 / 6,899 |
| controller `[:asset_host]` (3 levels) | 5,799 / 3,926 | 5,080 / 3,776 | 5,082 / 3,777 | 5,082 / 3,777 |
| plain `OrderedOptions` `.asset_host` | 3,746 / 3,053 | 3,748 / 3,051 | 3,680 / 3,469 | 3,885 / 3,352 |
| plain `OrderedOptions` `[:asset_host]` | 1,612 / 1,226 | 1,614 / 1,225 | 1,612 / 1,226 | 1,612 / 1,226 |

(no JIT / YJIT). The protected check is the only avoidable work that every inherited read pays; v2 gains at most
0.6% more without a JIT and loses 6–14% on `method_missing`
reads under YJIT, v3 is worse for plain reads. A walk of the parent chain in `InheritableOptions#[]` instead of
the default proc was not built: it would add a method and duplicate `Hash#[]`'s default handling for `fetch`,
`dig` and subclasses, and the check it removes is the same one. **So the one-line change stays the whole diff.**

## Exactness ([probe/](probe/))

* [`../oo1_probe.rb`](../oo1_probe.rb) on base and head: 0 of 4,229 read lines differ on 4.0.10 without JIT and with
  YJIT, and with ZJIT (call threshold 1) on 4.0.10 and master; each side's ZJIT output equals its interpreter output.
  646 of 1,012 `ext` lines (external `_get` calls, introspection, two contrived protected re-exports) differ, as before.
* `ordered_options_test` + `configurable_test`: 45 runs, 141 assertions, green on both.
* Action Pack (`test/abstract/*`, request forgery protection, base, helper, log subscriber): 529 runs, green on both.
  Action View (asset tag, URL, form tag, form helpers): 692 runs, green on both.
* Active Support suite without the Redis and Memcache stores: 5,205 runs; base the same 57 environmental failures as
  before, head those 57 plus `ContinuousIntegrationTest#test_parallel_group_cleans_up_temp_files_on_completion` (a
  temp-file listing race in `/tmp` with the base run going in parallel); that file passed 3 of 3 runs alone on each
  side.

## Reads per request ([counts/](counts/))

[`../count_census.rb`](../count_census.rb), Rails main `8b77cc819b`, 4.0.10 without JIT, 10 requests after 5 warm
ones, every census workload: reads that miss their own level, and the protected `_get` calls they make.

| App and workload | reads | protected calls | read most |
| --- | ---: | ---: | --- |
| writebook `GET book` | 98 | 368 | `asset_host`, `relative_url_root` 40 each |
| writebook `GET leaf` | 92 | 348 | same, 39 each |
| writebook `GET books` | 73 | 274 | same, 30 each |
| writebook `POST search` | 73 | 270 | same, 28 each |
| blog `GET article` | 33 | 101 | `allow_forgery_protection` 10, other CSRF settings 5 each |
| campfire `POST bot message` | 19 | 90 | `relative_url_root` 8, `asset_host` 7 |
| blog `GET articles` | 28 | 86 | CSRF settings |
| redprints-cfp `GET` pages | 21 | 67 | `logger`, asset settings 4 each |
| JSON and redirect responses | 2–8 | 4–21 | `logger`, CSRF checks |

## Per call ([body/](body/))

[`../oo1_body2.rb`](../oo1_body2.rb): the config chain of a request (AbstractController::Base, ActionController::Base
holding the values, ApplicationController, the controller class, the instance's copy, the view's copy), read the two
ways Rails reads it. Runner [`run_body.sh`](run_body.sh); benchmark-ips ran alone on CPU 14 (sibling idle).

Callgrind instructions per read, A/A in parentheses, all JIT cells JIT-flat:

| | `config[:allow_forgery_protection]` (controller) | `config.asset_host` (view) |
| --- | --- | --- |
| 4.0.10 no JIT | 5,350 → 4,652, −13.0% (0.04%) | 8,959 → 8,025, −10.4% (0.00%) |
| 4.0.10 YJIT | 3,618 → 3,452, −4.6% (0.00%) | 6,566 → 6,338, −3.5% (0.00%) |
| 4.0.10 ZJIT | 5,108 → 3,925, −23.2% (0.00%) | 8,205 → 6,650, −19.0% (0.02%) |
| master ZJIT | 5,138 → 3,961, −22.9% (0.00%) | 8,208 → 6,662, −18.8% (0.00%) |

benchmark-ips, best of N base/candidate/base rounds:

| | `config[:allow_forgery_protection]` | `config.asset_host` | A/A |
| --- | --- | --- | --- |
| 4.0.10 no JIT (3) | 1.75M → 2.11M i/s, +21.1% | 974.2k → 1.14M i/s, +17.5% | 0.29%, 1.01% |
| 4.0.10 YJIT (3) | 2.54M → 2.73M i/s, +7.4% | within noise | 3.47%, 3.72% |
| 4.0.10 YJIT (5) | 2.54M → 2.63M i/s, +3.4% | 1.32M → 1.39M i/s, +5.2% | 2.13%, 2.11% |
| 4.0.10 ZJIT (3) | 1.46M → 2.04M i/s, +39.5% | 891.5k → 1.15M i/s, +28.7% | 0.07%, 0.34% |
| master ZJIT (3) | 1.43M → 2.11M i/s | 859.2k → 1.14M i/s | not JIT-flat, no claim |

YJIT's wall-time gain is about its A/A, so the body states YJIT in instructions. On master,
`zjit-headline8` already compiles the protected send ([../README.md](../README.md)); ruby/ruby master and 4.0.10
don't.

`script/upstream-bench` change for this run: Ruby 4.0's ZJIT has no `compiled_side_exit_count`, so the JIT-flat gate
reads the other three counters there (body-numbers.md).
