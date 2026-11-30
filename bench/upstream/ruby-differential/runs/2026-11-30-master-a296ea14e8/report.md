# 2026-11-30-master-a296ea14e8: no new divergence

Compared with 2026-11-25-master-42a644f6e0 and known.json.


Gone since the previous run: discourse yjit (1), sure zjit (1)

| App | Mode | Tests | Differ | Seconds |
| --- | --- | ---: | ---: | ---: |
| blog | interp | 21 | 0 | 3 |
| blog | yjit | 21 | 0 | 4 |
| blog | zjit | 21 | 0 | 5 |
| blog | zjit1 | 21 | 0 | 9 |
| campfire | interp | 634 | 0 | 42 |
| campfire | yjit | 634 | 0 | 43 |
| campfire | zjit | 634 | 0 | 53 |
| campfire | zjit1 | 634 | 0 | 64 |
| casa | interp | 2992 | 0 | 163 |
| casa | yjit | 2992 | 0 | 152 |
| casa | zjit | 2992 | 0 | 196 |
| casa | zjit1 | 2992 | 0 | 194 |
| codetriage | interp | 219 | 0 | 12 |
| codetriage | yjit | 219 | 0 | 12 |
| codetriage | zjit | 219 | 0 | 14 |
| codetriage | zjit1 | 219 | 0 | 17 |
| discourse | interp | 22128 | 0 | 4211 |
| discourse | yjit | 22128 | 0 | 4061 |
| discourse | zjit | 22128 | 0 | 4221 |
| discourse | zjit1 | 22128 | 0 | 4254 |
| fizzy | interp | 1787 | 0 | 103 |
| fizzy | yjit | 1787 | 0 | 84 |
| fizzy | zjit | 1787 | 0 | 99 |
| fizzy | zjit1 | 1787 | 0 | 113 |
| hackatime | interp | 794 | 0 | 59 |
| hackatime | yjit | 794 | 0 | 52 |
| hackatime | zjit | 794 | 0 | 58 |
| hackatime | zjit1 | 794 | 0 | 67 |
| loomio | interp | 3660 | 0 | 595 |
| loomio | yjit | 3660 | 0 | 503 |
| loomio | zjit | 3660 | 0 | 597 |
| loomio | zjit1 | 3660 | 0 | 641 |
| mastodon | interp | 7748 | 0 | 1121 |
| mastodon | yjit | 7748 | 0 | 1148 |
| mastodon | zjit | 7748 | 0 | 1274 |
| mastodon | zjit1 | 7748 | 0 | 1510 |
| react-starter-kit | interp | 35 | 0 | 4 |
| react-starter-kit | yjit | 35 | 0 | 5 |
| react-starter-kit | zjit | 35 | 0 | 7 |
| react-starter-kit | zjit1 | 35 | 0 | 11 |
| redprints-cfp | interp | 50 | 0 | 12 |
| redprints-cfp | yjit | 50 | 0 | 12 |
| redprints-cfp | zjit | 50 | 0 | 15 |
| redprints-cfp | zjit1 | 50 | 0 | 21 |
| sure | interp | 14236 | 0 | 1208 |
| sure | yjit | 14236 | 0 | 1066 |
| sure | zjit | 14236 | 0 | 1109 |
| sure | zjit1 | 14236 | 0 | 1272 |
| thinkroom | interp | 833 | 0 | 40 |
| thinkroom | yjit | 833 | 0 | 40 |
| thinkroom | zjit | 833 | 0 | 47 |
| thinkroom | zjit1 | 833 | 0 | 61 |
| writebook | interp | 310 | 0 | 56 |
| writebook | yjit | 310 | 0 | 57 |
| writebook | zjit | 310 | 0 | 63 |
| writebook | zjit1 | 310 | 0 | 71 |

Loomio was rerun alone on this build (`run --apps loomio --force`) after the vendored-extension fix: the first
attempt loaded the other build's prism.so (ABI 4.1.0+6) through the shared Gemfile and booted in no mode.
