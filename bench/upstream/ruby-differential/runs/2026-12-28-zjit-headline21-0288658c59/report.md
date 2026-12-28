# 2026-12-28-zjit-headline21-0288658c59: no new divergence

Compared with 2026-12-21-zjit-headline20-d048c1f247 and known.json.


Gone since the previous run: campfire zjit1 (2)

| App | Mode | Tests | Differ | Seconds |
| --- | --- | ---: | ---: | ---: |
| blog | interp | 21 | 0 | 3 |
| blog | yjit | 21 | 0 | 4 |
| blog | zjit | 21 | 0 | 5 |
| blog | zjit1 | 21 | 0 | 9 |
| campfire | interp | 634 | 0 | 43 |
| campfire | yjit | 634 | 0 | 43 |
| campfire | zjit | 634 | 0 | 49 |
| campfire | zjit1 | 634 | 0 | 62 |
| casa | interp | 2992 | 0 | 152 |
| casa | yjit | 2992 | 0 | 147 |
| casa | zjit | 2992 | 0 | 188 |
| casa | zjit1 | 2992 | 0 | 180 |
| codetriage | interp | 219 | 0 | 11 |
| codetriage | yjit | 219 | 0 | 11 |
| codetriage | zjit | 219 | 0 | 14 |
| codetriage | zjit1 | 219 | 0 | 17 |
| discourse | interp | 22128 | 0 | 4433 |
| discourse | yjit | 22128 | 0 | 4251 |
| discourse | zjit | 22128 | 0 | 4281 |
| discourse | zjit1 | 22128 | 0 | 4601 |
| fizzy | interp | 1787 | 0 | 112 |
| fizzy | yjit | 1787 | 0 | 96 |
| fizzy | zjit | 1787 | 0 | 101 |
| fizzy | zjit1 | 1787 | 0 | 110 |
| hackatime | interp | 794 | 0 | 65 |
| hackatime | yjit | 794 | 0 | 58 |
| hackatime | zjit | 794 | 0 | 59 |
| hackatime | zjit1 | 794 | 0 | 69 |
| loomio | interp | 3660 | 0 | 706 |
| loomio | yjit | 3660 | 0 | 532 |
| loomio | zjit | 3660 | 0 | 623 |
| loomio | zjit1 | 3660 | 0 | 677 |
| mastodon | interp | 7748 | 0 | 1248 |
| mastodon | yjit | 7748 | 0 | 1278 |
| mastodon | zjit | 7748 | 0 | 1266 |
| mastodon | zjit1 | 7748 | 0 | 1579 |
| react-starter-kit | interp | 35 | 0 | 4 |
| react-starter-kit | yjit | 35 | 0 | 5 |
| react-starter-kit | zjit | 35 | 0 | 6 |
| react-starter-kit | zjit1 | 35 | 0 | 11 |
| redprints-cfp | interp | 50 | 0 | 14 |
| redprints-cfp | yjit | 50 | 0 | 11 |
| redprints-cfp | zjit | 50 | 0 | 15 |
| redprints-cfp | zjit1 | 50 | 0 | 23 |
| sure | interp | 14236 | 0 | 1194 |
| sure | yjit | 14236 | 0 | 1064 |
| sure | zjit | 14236 | 0 | 1153 |
| sure | zjit1 | 14236 | 0 | 1211 |
| thinkroom | interp | 833 | 0 | 41 |
| thinkroom | yjit | 833 | 0 | 41 |
| thinkroom | zjit | 833 | 0 | 46 |
| thinkroom | zjit1 | 833 | 0 | 63 |
| writebook | interp | 310 | 0 | 55 |
| writebook | yjit | 310 | 0 | 57 |
| writebook | zjit | 310 | 0 | 61 |
| writebook | zjit1 | 310 | 0 | 70 |

## The singleton-prepend stub divergence is gone (added by hand)

headline20's two Campfire zjit1 failures (the "Gone" line above) do not show here. headline21 does not carry
`e93c3a1fe4` "ZJIT: Specialize sends on singleton instances via real class" (not among its last 400 commits under that
or a similar subject), and `repros/singleton_prepend_stub.rb` prints ok in every mode. `repros/zsuper_kw_fwd.rb` (#1133)
also still prints ok in every mode.
