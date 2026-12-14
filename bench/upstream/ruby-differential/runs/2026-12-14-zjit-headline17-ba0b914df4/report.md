# 2026-12-14-zjit-headline17-ba0b914df4: no new divergence

Compared with 2026-11-30-zjit-headline8-58ce40c2ca and known.json.


Gone since the previous run: casa zjit (2270), casa zjit1 (2271), discourse zjit (16769), discourse zjit1 (765), hackatime zjit (625), hackatime zjit1 (630), loomio zjit (2195), loomio zjit1 (2196), mastodon zjit (7748), mastodon zjit1 (7748), sure zjit (1), sure zjit1 (1)

| App | Mode | Tests | Differ | Seconds |
| --- | --- | ---: | ---: | ---: |
| blog | interp | 21 | 0 | 3 |
| blog | yjit | 21 | 0 | 4 |
| blog | zjit | 21 | 0 | 5 |
| blog | zjit1 | 21 | 0 | 11 |
| campfire | interp | 634 | 0 | 38 |
| campfire | yjit | 634 | 0 | 41 |
| campfire | zjit | 634 | 0 | 52 |
| campfire | zjit1 | 634 | 0 | 64 |
| casa | interp | 2992 | 0 | 151 |
| casa | yjit | 2992 | 0 | 139 |
| casa | zjit | 2992 | 0 | 174 |
| casa | zjit1 | 2992 | 0 | 182 |
| codetriage | interp | 219 | 0 | 11 |
| codetriage | yjit | 219 | 0 | 11 |
| codetriage | zjit | 219 | 0 | 13 |
| codetriage | zjit1 | 219 | 0 | 17 |
| discourse | interp | 22128 | 0 | 3931 |
| discourse | yjit | 22128 | 0 | 3756 |
| discourse | zjit | 22128 | 0 | 3965 |
| discourse | zjit1 | 22128 | 0 | 4116 |
| fizzy | interp | 1787 | 0 | 99 |
| fizzy | yjit | 1787 | 0 | 83 |
| fizzy | zjit | 1787 | 0 | 97 |
| fizzy | zjit1 | 1787 | 0 | 110 |
| hackatime | interp | 794 | 0 | 57 |
| hackatime | yjit | 794 | 0 | 51 |
| hackatime | zjit | 794 | 0 | 60 |
| hackatime | zjit1 | 794 | 0 | 66 |
| loomio | interp | 3660 | 0 | 596 |
| loomio | yjit | 3660 | 0 | 500 |
| loomio | zjit | 3660 | 0 | 645 |
| loomio | zjit1 | 3660 | 0 | 684 |
| mastodon | interp | 7748 | 0 | 1074 |
| mastodon | yjit | 7748 | 0 | 1101 |
| mastodon | zjit | 7748 | 0 | 1235 |
| mastodon | zjit1 | 7748 | 0 | 1492 |
| react-starter-kit | interp | 35 | 0 | 4 |
| react-starter-kit | yjit | 35 | 0 | 4 |
| react-starter-kit | zjit | 35 | 0 | 7 |
| react-starter-kit | zjit1 | 35 | 0 | 14 |
| redprints-cfp | interp | 50 | 0 | 10 |
| redprints-cfp | yjit | 50 | 0 | 11 |
| redprints-cfp | zjit | 50 | 0 | 16 |
| redprints-cfp | zjit1 | 50 | 0 | 24 |
| sure | interp | 14236 | 0 | 1099 |
| sure | yjit | 14236 | 0 | 983 |
| sure | zjit | 14236 | 0 | 1082 |
| sure | zjit1 | 14236 | 0 | 1210 |
| thinkroom | interp | 833 | 0 | 35 |
| thinkroom | yjit | 833 | 0 | 37 |
| thinkroom | zjit | 833 | 0 | 48 |
| thinkroom | zjit1 | 833 | 0 | 63 |
| writebook | interp | 310 | 0 | 55 |
| writebook | yjit | 310 | 0 | 55 |
| writebook | zjit | 310 | 0 | 62 |
| writebook | zjit1 | 310 | 0 | 70 |

## Shopify/ruby#1133 is gone (added by hand)

Every difference #1133 caused on headline8 `58ce40c2ca` is gone here (the "Gone" line above), and Sure zjit and zjit1
run to the end instead of hanging. `repros/zsuper_kw_fwd.rb` prints ok on the interpreter, `--yjit`, `--zjit` and
thresholds 1 and 2. The fix is in k0kubun's rebased "ZJIT: Specialize zsuper from methods with keyword parameters":
the zsuper is no longer specialized when the callee is forwardable (`(...)`), with new tests
`test_zsuper_with_keyword_params_to_forwardable*`. headline8's version (`08b187a41d`) lacks that filter; it first
appears in zjit-headline13 `419ef6f92b` and is `ba0b914df4` here, the branch tip (committed 2026-12-10).
The 2026-12-07 run (master `5e05eb5748`, headline13 `419ef6f92b`) was not kept: the orb paused mid-run for six days.
