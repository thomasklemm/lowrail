# 2026-12-21-zjit-headline20-d048c1f247: 1 run(s) with new differences

Compared with 2026-12-14-zjit-headline17-ba0b914df4 and known.json.

* **campfire zjit1**: 2 new (2 differ in all; 2 Minitest::Assertion)
  * `WebPush::ConnectionsTest#test_a_delivery_to_another_address_never_reuses_a_connection`: alone interp pass/pass/pass; zjit pass/pass/pass; zjit1 pass/pass/pass
  * `Users::ProfilesControllerTest#test_changing_the_password_along_with_the_avatar_still_signs_this_browser_back_in_and_closes_live_connections`: alone interp pass/pass/pass; zjit pass/pass/pass; zjit1 pass/pass/pass

| App | Mode | Tests | Differ | Seconds |
| --- | --- | ---: | ---: | ---: |
| blog | interp | 21 | 0 | 3 |
| blog | yjit | 21 | 0 | 4 |
| blog | zjit | 21 | 0 | 5 |
| blog | zjit1 | 21 | 0 | 9 |
| campfire | interp | 634 | 0 | 42 |
| campfire | yjit | 634 | 0 | 46 |
| campfire | zjit | 634 | 0 | 51 |
| campfire | zjit1 | 634 | 2 | 62 |
| casa | interp | 2992 | 0 | 139 |
| casa | yjit | 2992 | 0 | 136 |
| casa | zjit | 2992 | 0 | 164 |
| casa | zjit1 | 2992 | 0 | 163 |
| codetriage | interp | 219 | 0 | 11 |
| codetriage | yjit | 219 | 0 | 11 |
| codetriage | zjit | 219 | 0 | 14 |
| codetriage | zjit1 | 219 | 0 | 17 |
| discourse | interp | 22128 | 0 | 3826 |
| discourse | yjit | 22128 | 0 | 3676 |
| discourse | zjit | 22128 | 0 | 4554 |
| discourse | zjit1 | 22128 | 0 | 4790 |
| fizzy | interp | 1787 | 0 | 97 |
| fizzy | yjit | 1787 | 0 | 81 |
| fizzy | zjit | 1787 | 0 | 91 |
| fizzy | zjit1 | 1787 | 0 | 97 |
| hackatime | interp | 794 | 0 | 58 |
| hackatime | yjit | 794 | 0 | 52 |
| hackatime | zjit | 794 | 0 | 59 |
| hackatime | zjit1 | 794 | 0 | 66 |
| loomio | interp | 3660 | 0 | 592 |
| loomio | yjit | 3660 | 0 | 511 |
| loomio | zjit | 3660 | 0 | 593 |
| loomio | zjit1 | 3660 | 0 | 657 |
| mastodon | interp | 7748 | 0 | 1039 |
| mastodon | yjit | 7748 | 0 | 1073 |
| mastodon | zjit | 7748 | 0 | 1250 |
| mastodon | zjit1 | 7748 | 0 | 1531 |
| react-starter-kit | interp | 35 | 0 | 3 |
| react-starter-kit | yjit | 35 | 0 | 5 |
| react-starter-kit | zjit | 35 | 0 | 6 |
| react-starter-kit | zjit1 | 35 | 0 | 11 |
| redprints-cfp | interp | 50 | 0 | 10 |
| redprints-cfp | yjit | 50 | 0 | 12 |
| redprints-cfp | zjit | 50 | 0 | 14 |
| redprints-cfp | zjit1 | 50 | 0 | 20 |
| sure | interp | 14236 | 0 | 1054 |
| sure | yjit | 14236 | 0 | 965 |
| sure | zjit | 14236 | 0 | 975 |
| sure | zjit1 | 14236 | 0 | 1144 |
| thinkroom | interp | 833 | 0 | 35 |
| thinkroom | yjit | 833 | 0 | 38 |
| thinkroom | zjit | 833 | 0 | 42 |
| thinkroom | zjit1 | 833 | 0 | 58 |
| writebook | interp | 310 | 0 | 57 |
| writebook | yjit | 310 | 0 | 57 |
| writebook | zjit | 310 | 0 | 60 |
| writebook | zjit1 | 310 | 0 | 68 |

## Campfire zjit1: a new divergence (added by hand)

Not an app flake. The two tests fail in every full Campfire run at `--zjit --zjit-call-threshold=1` on headline20
(3 of 3 repeats, same two tests, `Minitest::Assertion`), pass on the interpreter and at `--zjit`, and pass in all
modes on headline17 `ba0b914df4` (3 of 3). Each test's own file alone reproduces it; the single test alone does not.
Both are Mocha stubs that compiled code bypasses: the real `Net::HTTP#start`/`#request` and the real
`ActionCable.server.remote_connections` run instead of the stubbed ones.

Standalone repro [`repros/singleton_prepend_stub.rb`](../../repros/singleton_prepend_stub.rb): a method called on an
object, then a module prepended to that object's singleton class, then the method defined in that module (what
Mocha does). Compiled code keeps calling the original method.

| Ruby | interp | `--yjit` | `--zjit` | threshold 1 | threshold 2 |
| --- | --- | --- | --- | --- | --- |
| headline20 `d048c1f247` | ok | ok | ok | **got :real** | ok |
| headline17 `ba0b914df4` | ok | ok | ok | ok | ok |
| master `7bc5bc38c7` | ok | ok | ok | ok | ok |

**First bad commit** (`git bisect run` with `bisect-test.sh` over `8018908f8a..d048c1f247`, 450 commits, 9 steps,
[log](bisect-singleton-prepend.log)): **`e93c3a1fe4`** "ZJIT: Specialize sends on singleton instances via real
class" (k0kubun, 2026-12-17); its parent `c4d19e8345` is good. Installed as full Rubies, `e93c3a1fe4` fails the two
Campfire test files at zjit1 (2 of 2 runs, the same two tests) and `c4d19e8345` passes them (2 of 2). A plain revert
on headline20 conflicts with later commits, so no revert build was run.

**Ownership.** On headline20 only; not on headline17–19 or master. No matching Shopify/ruby issue, ruby/ruby PR or
bugs.ruby-lang.org report (searched: zjit singleton/prepend/stub/mocha, "singleton instances"). Nearest: Shopify/ruby
#1120 "Figure out what to do with no singleton assumptions" (open, no detail), ruby/ruby #19669 (closed).

**Independent check (2026-12-21, coordinator).** Reproduced on separate builds; also fails with default `--zjit` when the
module is on the object before warm-up. Cause and a two-line probe in [validation-2026-12-21](validation-2026-12-21/README.md).
