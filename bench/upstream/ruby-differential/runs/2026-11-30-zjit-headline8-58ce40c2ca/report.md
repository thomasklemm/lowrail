# 2026-11-30-zjit-headline8-58ce40c2ca: 2 run(s) with new differences

Compared with 2026-11-25-zjit-headline2-f2c3f457ff and known.json.

* **discourse zjit1**: 765 new (765 differ in all; 765 TypeError)
  * `./spec/models/about_spec.rb[1:3:1]`
  * `./spec/models/about_spec.rb[1:3:2]`
  * `./spec/models/about_spec.rb[1:3:3]`
  * `./spec/models/about_spec.rb[1:4:1:1]`
  * `./spec/models/about_spec.rb[1:4:1:2]`
* **mastodon zjit1**: 7748 new (7748 differ in all; )
  * `./spec/chewy/accounts_index_spec.rb[1:2:1]`
  * `./spec/chewy/instances_index_spec.rb[1:2:1]`
  * `./spec/chewy/public_statuses_index_spec.rb[1:2:1]`
  * `./spec/chewy/statuses_index_spec.rb[1:2:1]`
  * `./spec/chewy/tags_index_spec.rb[1:2:1]`

| App | Mode | Tests | Differ | Seconds |
| --- | --- | ---: | ---: | ---: |
| blog | interp | 21 | 0 | 3 |
| blog | yjit | 21 | 0 | 4 |
| blog | zjit | 21 | 0 | 5 |
| blog | zjit1 | 21 | 0 | 10 |
| campfire | interp | 634 | 0 | 40 |
| campfire | yjit | 634 | 0 | 42 |
| campfire | zjit | 634 | 0 | 57 |
| campfire | zjit1 | 634 | 0 | 63 |
| casa | interp | 2992 | 0 | 162 |
| casa | yjit | 2992 | 0 | 147 |
| casa | zjit | 2992 | 2270 | 57 |
| casa | zjit1 | 2992 | 2271 | 65 |
| codetriage | interp | 219 | 0 | 11 |
| codetriage | yjit | 219 | 0 | 11 |
| codetriage | zjit | 219 | 0 | 13 |
| codetriage | zjit1 | 219 | 0 | 17 |
| discourse | interp | 22128 | 0 | 4185 |
| discourse | yjit | 22128 | 0 | 4065 |
| discourse | zjit | 22126 | 16769 | 599 |
| discourse | zjit1 | 22128 | 765 | 4231 |
| fizzy | interp | 1787 | 0 | 102 |
| fizzy | yjit | 1787 | 0 | 86 |
| fizzy | zjit | 1787 | 0 | 95 |
| fizzy | zjit1 | 1787 | 0 | 106 |
| hackatime | interp | 794 | 0 | 58 |
| hackatime | yjit | 794 | 0 | 52 |
| hackatime | zjit | 794 | 625 | 16 |
| hackatime | zjit1 | 794 | 630 | 21 |
| loomio | interp | 3660 | 0 | 675 |
| loomio | yjit | 3660 | 0 | 576 |
| loomio | zjit | 3660 | 2195 | 273 |
| loomio | zjit1 | 3660 | 2196 | 278 |
| mastodon | interp | 7748 | 0 | 1117 |
| mastodon | yjit | 7748 | 0 | 1144 |
| mastodon | zjit | 0 | 7748 | 21 |
| mastodon | zjit1 | 0 | 7748 | 32 |
| react-starter-kit | interp | 35 | 0 | 3 |
| react-starter-kit | yjit | 35 | 0 | 5 |
| react-starter-kit | zjit | 35 | 0 | 8 |
| react-starter-kit | zjit1 | 35 | 0 | 13 |
| redprints-cfp | interp | 50 | 0 | 11 |
| redprints-cfp | yjit | 50 | 0 | 12 |
| redprints-cfp | zjit | 50 | 0 | 16 |
| redprints-cfp | zjit1 | 50 | 0 | 23 |
| sure | interp | 14236 | 0 | 1201 |
| sure | yjit | 14236 | 0 | 1069 |
| sure | zjit |  | no outcomes | 3536 |
| sure | zjit1 |  | no outcomes | 4161 |
| thinkroom | interp | 833 | 0 | 38 |
| thinkroom | yjit | 833 | 0 | 40 |
| thinkroom | zjit | 833 | 0 | 50 |
| thinkroom | zjit1 | 833 | 0 | 66 |
| writebook | interp | 310 | 0 | 55 |
| writebook | yjit | 310 | 0 | 57 |
| writebook | zjit | 310 | 0 | 63 |
| writebook | zjit1 | 310 | 0 | 71 |

## Attribution (added by hand)

Both new differences are [Shopify/ruby#1133](https://github.com/Shopify/ruby/issues/1133), not a new divergence.
headline8 still carries the #1133 commit, rebased as `08b187a41d` "ZJIT: Specialize zsuper from methods with keyword
parameters" (headline8's second-to-last commit). `repros/zsuper_kw_fwd.rb` still raises `TypeError` at `--zjit` and
`--zjit-call-threshold=2` on headline8, ok on the interpreter, `--yjit` and threshold 1.

* **Discourse zjit1** (765, all `TypeError: no implicit conversion of Array into Hash`) and **Mastodon zjit1**
  (`before(:suite)` fails in `db/seeds/03_roles.rb` with the same `TypeError`, 0 examples) are new at threshold 1;
  on headline2 #1133 hit both apps only at the default threshold.
* The 10 sampled tests (5 per app, `reruns.json`) fail alone at zjit1 in 8 of 10 (2 Mastodon pass alone in every mode).
  On headline8 with `08b187a41d` reverted (`da7b514f60`, local, installed over a copy of headline8's prefix) all 10
  pass 3 of 3 on the interpreter, at `--zjit` and at threshold 1 ([`reruns-revert-08b187a41d.json`](reruns-revert-08b187a41d.json)).
* Sure zjit and zjit1 hung at `Import::CategoryMappingTest#…concurrent_imports` after 237 tests (with #1133
  `TypeError`s before it), as on headline2, and were stopped at 59 and 69 min: no outcomes.
