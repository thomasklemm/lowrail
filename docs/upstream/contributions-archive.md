# Upstream contributions: older counts and explanations

Moved out of the [ledger](contributions.md) on 2027-01-01 and kept as written: the counts from 2026-11-17 to
2026-12-19, and the German explanations of November candidates. Current state: [inventory](inventory.md).

## Counts (2026-12-19)

**2026-12-22, after opening EH1: 277 PRs across 47 repositories: 166 merged, 62 closed unmerged, 49 open (no drafts)**, from the 2026-12-21 23:10 UTC search plus the changes since. The details below are from 2026-12-19.

**263 PRs across 45 repositories: 159 merged, 57 closed unmerged, 47 open (no drafts).** The [full ledger](../../bench/upstream/inventory/2026-12-18/inventory.tsv) lists every PR and issue with dates and queue IDs. We combined three paged searches for `author:thomasklemm created:>=2026-10-19 -user:thomasklemm -org:argos-ri` and excluded 44 roundhouse-rb/roundhouse items. Only GitHub merges count as merged. [Search and timeline evidence](../../bench/upstream/inventory/2026-12-18/README.md).

Since December 14, luke-gru merged [LEC1](https://github.com/ruby/ruby/pull/20782) and skryukov merged [INRP1](https://github.com/inertiajs/inertia-rails/pull/449) on December 17. nobu merged [SHK1](https://github.com/ruby/ruby/pull/20266) and [PEV1](https://github.com/ruby/ruby/pull/20302) on December 18. LEC1 opened after the last count. No additional PR closed unmerged.

### Issues (2026-12-19)

**22 issues: 9 open, 13 closed.** [Herb #2892](https://github.com/marcoroth/herb/issues/2892) closed December 16 and [Scenic #466](https://github.com/scenic-views/scenic/issues/466) December 17. Both linked fixes merged ([Herb #3008](https://github.com/marcoroth/herb/pull/3008), [Scenic #468](https://github.com/scenic-views/scenic/pull/468)). [strscan#223](https://github.com/ruby/strscan/issues/223) closed on December 11. The subsequent report went to [#237](https://github.com/ruby/strscan/issues/237), addressed by [the compatibility workaround](https://github.com/ruby/strscan/pull/238) on December 13. [Shopify/ruby#1133](https://github.com/Shopify/ruby/issues/1133) stays open without comments. [k0kubun's guard](https://github.com/k0kubun/ruby/commit/419ef6f92bcc0a6b573da5aec24d4f793c65f20d) excludes forwardable callees from keyword expansion on headline13–17. This is a source check, not a rerun.

## Counts (2026-12-01)

Every pull request and issue by `thomasklemm` created on or after 2026-10-19, read on 2026-12-01 at 06:50 UTC through
GraphQL search, then each one read in full: state, merge and close events, commits and force-pushes with their
authors, comments, reviews and review threads, and CI on the head and on the base branch. Mergeability and CI of
the open PRs were read again at 06:57 UTC. The raw data and the scripts that read it are in
[bench/upstream/inventory/2026-12-01](../../bench/upstream/inventory/2026-12-01/README.md). Every number in this section comes from
`inventory.json` there.

```
author:thomasklemm is:pr created:>=2026-10-19 -user:thomasklemm -org:argos-ri      305 PRs
author:thomasklemm is:issue created:>=2026-10-19 -user:thomasklemm -org:argos-ri    22 issues
```

The rules of [Counts (2026-11-27)](#counts-2026-11-27) still apply. roundhouse-rb/roundhouse is left out (44 PRs: 37
merged, 7 closed). aws/aws-sdk-ruby#3041 and croaky/recipient_interceptor#8 were created before 2026-10-19 and do not
appear. Merged means GitHub's `mergedAt`, so ankane/blind_index#62 counts as closed.

**Since 2026-10-19: 261 PRs in 45 repositories. 152 merged, 55 open, 0 drafts, 54 closed.** The 2026-11-28 read had
243, 142, 48, 0 and 53. 22 issues: 12 open, 10 closed.

| Repository | Opened | Merged | Open | Draft | Closed |
| --- | ---: | ---: | ---: | ---: | ---: |
| rails/rails | 123 | 93 | 4 | 0 | 26 |
| ruby/ruby | 47 | 17 | 11 | 0 | 19 |
| ruby/ruby-bench | 12 | 5 | 5 | 0 | 2 |
| hashie/hashie | 9 | 9 | 0 | 0 | 0 |
| Shopify/rubydex | 8 | 0 | 7 | 0 | 1 |
| inertiajs/inertia-rails | 7 | 6 | 1 | 0 | 0 |
| rmosolgo/graphql-ruby | 4 | 3 | 1 | 0 | 0 |
| ruby-i18n/i18n | 4 | 0 | 4 | 0 | 0 |
| sparklemotion/sqlite3-ruby | 4 | 2 | 2 | 0 | 0 |
| rubocop/rubocop-performance | 3 | 0 | 3 | 0 | 0 |
| activerecord-hackery/ransack | 2 | 2 | 0 | 0 | 0 |
| basecamp/once-campfire | 2 | 0 | 1 | 0 | 1 |
| rack/rack | 2 | 0 | 2 | 0 | 0 |
| rubycdp/ferrum | 2 | 1 | 0 | 0 | 1 |
| tzinfo/tzinfo | 2 | 0 | 2 | 0 | 0 |
| ankane/blind_index | 1 | 0 | 0 | 0 | 1 |
| basecamp/thruster | 1 | 0 | 1 | 0 | 0 |
| cabo/cbor-ruby | 1 | 0 | 0 | 0 | 1 |
| caxlsx/caxlsx | 1 | 1 | 0 | 0 | 0 |
| ClosureTree/with_advisory_lock | 1 | 0 | 1 | 0 | 0 |
| coorasse/cancancan | 1 | 0 | 1 | 0 | 0 |
| discourse/discourse | 1 | 0 | 1 | 0 | 0 |
| freerange/mocha | 1 | 0 | 1 | 0 | 0 |
| getlago/lago-expression | 1 | 0 | 1 | 0 | 0 |
| IAPark/tiktoken_ruby | 1 | 0 | 0 | 0 | 1 |
| MiniProfiler/rack-mini-profiler | 1 | 1 | 0 | 0 | 0 |
| mperham/connection_pool | 1 | 1 | 0 | 0 | 0 |
| pond/scimitar | 1 | 0 | 0 | 0 | 1 |
| PostHog/posthog-ruby | 1 | 1 | 0 | 0 | 0 |
| rails/importmap-rails | 1 | 0 | 1 | 0 | 0 |
| rails/propshaft | 1 | 0 | 1 | 0 | 0 |
| rails/solid_cable | 1 | 1 | 0 | 0 | 0 |
| rubocop/rubocop-rails | 1 | 1 | 0 | 0 | 0 |
| ruby/bigdecimal | 1 | 1 | 0 | 0 | 0 |
| ruby/date | 1 | 1 | 0 | 0 | 0 |
| ruby/prism | 1 | 1 | 0 | 0 | 0 |
| ruby/uri | 1 | 0 | 1 | 0 | 0 |
| rubycdp/cuprite | 1 | 1 | 0 | 0 | 0 |
| sferik/duel-ruby | 1 | 1 | 0 | 0 | 0 |
| Shopify/tapioca | 1 | 0 | 1 | 0 | 0 |
| skryukov/rails_vite | 1 | 1 | 0 | 0 | 0 |
| slack-ruby/slack-ruby-client | 1 | 1 | 0 | 0 | 0 |
| sparklemotion/nokogiri | 1 | 0 | 1 | 0 | 0 |
| trailblazer/cells-rails | 1 | 0 | 1 | 0 | 0 |
| whomwah/rqrcode_core | 1 | 1 | 0 | 0 | 0 |
| **45 repositories** | **261** | **152** | **55** | **0** | **54** |

**Changes since the 2026-11-27 list** ([data/contributions-2026-11-27.tsv](data/contributions-2026-11-27.tsv)):

* Merged: rails/rails#60024 (ASC1), #60043 (QCK1); hashie/hashie#660 (HD2), #661 (HM2), #662 (HM5), #663 (HD3), #664
  (HDC1), #668 (HD4), #674 (HM6); rails/solid_cable#105 (SCB1); slack-ruby/slack-ruby-client#620 (SRC1);
  sferik/duel-ruby#9 (DUEL2); PostHog/posthog-ruby#395 (PHR1, 2026-11-30 12:41 UTC by marandaneto);
  MiniProfiler/rack-mini-profiler#670 (RMP670, **2026-12-01 06:28 UTC by nateberkopec**, 28 days after opening; he
  merged master into the branch first and did not change our commit).
* Closed: Shopify/rubydex#1114 (RDX4), closed by us 2026-11-30 with Thomas's approval.
* Opened and still open: ruby/uri#276 (UR1), ruby/ruby#20266 (SHK1), #20267 (URF1), #20302 (PEV1), Shopify/rubydex
  #1111–#1113, #1115, #1116, #1118, #1119 (RDX1–3, 5, 8, 7, 9), rails/rails#60071 (EM1), #60072 (RF1), #60073 (PM3)
  and basecamp/thruster#167. **thruster#167 has no queue item and was not recorded anywhere in Lowrail before this
  read.** It was opened 2026-11-30 21:57 UTC, and Copilot's review approves it.
* Ledger fixes: the watcher's commits of this morning had already moved rack-mini-profiler#670 to [Merged](contributions.md#merged)
  and added the four new open PRs under [Open](contributions.md#open). This read added the merge facts to #670 and corrected
  thruster#167, which the watcher had tagged RBW1 (that item is ruby/ruby-bench#575). rubydex#1114 got a
  [Closed](contributions.md#closed) entry, and blind_index#62 is listed under Closed too. The 22 issues are listed below; 10 of them
  had no entry here.
* Queue: BI1 is `closed` (it was `merged`), as on GitHub; RMP670 (set `merged` by the watcher) gained its merge note. The item for
  rails/rails#59630 (R1) gained its closing reason. 14 merged items gained `merged_head`: ASC1, DUEL2, HD2, HD3, HD4,
  HDC1, HM2, HM5, HM6, PHR1, QCK1, RMP670, SCB1 and SRC1. Every other item with a PR matches GitHub's state.
  CF320, CF345, CF346, CF347 and CF352 are open Campfire PRs from before 2026-10-19, outside these counts.

**How the merged PRs landed:** 133 of 152 landed as our head, or as our head plus a merge of the base branch. 19 have
someone else's commit or force-push, and all of them merged before 2026-11-28. The
[merged audit](merged-audit.md#2026-11-27-what-landed-against-our-last-reviewed-heads) covers all 19, and
blind_index#62 too. It deliberately did not re-review skryukov's eleven commits on inertia-rails#436. No PR merged after
the audit was changed by a maintainer (`landed` in `inventory.json`).

**Red CI:** on the open heads, six PRs have a failing check: ruby/ruby#19492, #20169, rack/rack#2557,
freerange/mocha#809, trailblazer/cells-rails#75 and discourse/discourse#45658 (cancelled). None of these failures
comes from our change:

* rack#2557 and mocha#809 fail the same jobs on their base branch.
* The Windows 11-arm jobs on #19492 stopped at an MSVC internal compiler error (`thread_sync.c(446)`) before any
  test ran; master hit the same jobs 51 times in 192 runs on 11-13 to 11-17 and has been green since (checked 2026-12-14).
* #20169 timed out in `TestIO#test_copy_stream_socket6` in tarball-test's Windows 2025 job; master hit the same
  timeout in the same job on 2026-11-28 (checked 2026-12-14).
* cells-rails fails from dependency drift on a master with no CI run since 2024 (checked from the logs 2026-11-20).

**Conflicts:** ruby/ruby#19912 (ZS1) conflicts with master in `zjit.c` and `zjit/src/cruby_bindings.inc.rs`. These
are code files, not CHANGELOG, so `script/pr-queue rebase` doesn't apply. ruby/ruby#19487 and #19659 were
rebased onto master 043c01dae5 and pushed 2026-12-14. The other 54 open PRs merge cleanly.

**Comments waiting on us:** none. On every open PR, our reply comes after the last human comment, review or inline
thread. The latest replies are to skipkayhil on rails/rails#60072 (05:23 UTC question, 06:31 UTC answer) and to
jeremyevans on rack/rack#2557 (done in e348e55). On merged and closed PRs and on issues, nothing still asks us for
something:

* dblock's two suggestions on hashie#662 became hashie#663 and #664.
* scarroll32's ping request on rails#59671 was answered (Ransack 6.1.3 released).
* XrXr's note on Shopify/ruby#1131 points to his Redmine Bug #22562 and asks nothing.

### Open upstream (2026-12-01, 06:57 UTC)

55 open PRs, all ready, none a draft. Rows of PRs that merged or closed since were removed and some newer PRs added;
the [inventory](inventory.md) is complete. Age in days on 2026-12-01. "Waits on" names the maintainer who last acted, or
"us".

| PR | Item | Opened | Age | Merge | Waits on | Status |
| --- | --- | --- | ---: | --- | --- | --- |
| [Shopify/tapioca#2748](https://github.com/Shopify/tapioca/pull/2748) | TAP2748 | 2026-10-20 | 42 d | mergeable | maintainers | no response; tapioca merged others since (last 2026-11-26) |
| [rails/importmap-rails#336](https://github.com/rails/importmap-rails/pull/336) | IMP336 | 2026-10-22 | 40 d | mergeable | maintainers | no response; no merge in the repo since 2026-10-09 |
| [rubocop/rubocop-performance#550](https://github.com/rubocop/rubocop-performance/pull/550) | RCP550 | 2026-10-22 | 40 d | mergeable | maintainers | no response; #556 (another author) merged 2026-11-08 |
| [ruby/ruby#19487](https://github.com/ruby/ruby/pull/19487) | RUBY19487 | 2026-10-22 | 40 d | mergeable | k0kubun | approved 2026-10-22, not merged; rebased onto master 043c01dae5 and pushed 2026-12-14 (conflict in adjacent tests only) |
| [ruby/ruby#19492](https://github.com/ruby/ruby/pull/19492) | RUBY19492 | 2026-10-22 | 40 d | mergeable | k0kubun | approved 2026-10-22, not merged; rebased onto master 5bac883f07 and pushed 2026-12-16 for a fresh CI (the old red Windows 11-arm jobs were an MSVC compiler crash that also hit master) |
| [rubocop/rubocop-performance#551](https://github.com/rubocop/rubocop-performance/pull/551) | RCP551 | 2026-10-22 | 40 d | mergeable | maintainers | no response; #556 merged 2026-11-08 |
| [rubocop/rubocop-performance#552](https://github.com/rubocop/rubocop-performance/pull/552) | RCP552 | 2026-10-22 | 40 d | mergeable | maintainers | no response; #556 merged 2026-11-08 |
| [ruby/ruby#19659](https://github.com/ruby/ruby/pull/19659) | RUBY19659 | 2026-11-02 | 29 d | mergeable | XrXr | his 2026-11-24 changes request answered with the redesign 2026-11-25; the request still shows; rebased onto master 043c01dae5 (logic resolution in `hir.rs`, Opus approved) and pushed 2026-12-14 |
| [rails/rails#59565](https://github.com/rails/rails/pull/59565) | PR59565 | 2026-11-03 | 28 d | mergeable | maintainers | no response |
| [ruby-i18n/i18n#763](https://github.com/ruby-i18n/i18n/pull/763) | I18N763 | 2026-11-03 | 28 d | mergeable | maintainers | no response; no merge in the repo since 2026-10-24 |
| [ruby-i18n/i18n#764](https://github.com/ruby-i18n/i18n/pull/764) | I18N764 | 2026-11-03 | 28 d | mergeable | maintainers | no response |
| [ruby-i18n/i18n#765](https://github.com/ruby-i18n/i18n/pull/765) | I18N765 | 2026-11-03 | 28 d | mergeable | maintainers | no response |
| [getlago/lago-expression#91](https://github.com/getlago/lago-expression/pull/91) | LAGO91 | 2026-11-03 | 28 d | mergeable | maintainers | no response; last merge in the repo 2026-11-02 |
| [ruby/ruby#19681](https://github.com/ruby/ruby/pull/19681) | RUBY19681 | 2026-11-03 | 28 d | mergeable | k0kubun | his lobsters question (2026-11-25) answered the same day; rebased onto master fa58f5ab5f and pushed 2026-12-19 (test-only conflict in `lir.rs`); body numbers updated 2027-01-01 |
| [ruby-i18n/i18n#766](https://github.com/ruby-i18n/i18n/pull/766) | I18N766 | 2026-11-03 | 28 d | mergeable | maintainers | no response |
| [rails/propshaft#289](https://github.com/rails/propshaft/pull/289) | PSH289 | 2026-11-03 | 28 d | mergeable | maintainers | no response; #290 (another author) merged 2026-11-13 |
| [rack/rack#2550](https://github.com/rack/rack/pull/2550) | RACK2550 | 2026-11-04 | 27 d | mergeable | jeremyevans | approved 2026-11-04, not merged |
| [sparklemotion/nokogiri#3759](https://github.com/sparklemotion/nokogiri/pull/3759) | NOKO3759 | 2026-11-04 | 27 d | mergeable | flavorjones | "I'll review today or tomorrow" (2026-11-05) |
| [discourse/discourse#45658](https://github.com/discourse/discourse/pull/45658) | DS1 | 2026-11-05 | 26 d | mergeable | maintainers | no response; the one non-green job was cancelled |
| [trailblazer/cells-rails#75](https://github.com/trailblazer/cells-rails/pull/75) | CELLS75 | 2026-11-05 | 26 d | mergeable | apotonick | his question answered 2026-11-05; red jobs are dependency drift on a master untested since 2024; leave open (Thomas, 2026-11-20) |
| [ruby/ruby-bench#569](https://github.com/ruby/ruby-bench/pull/569) | RB569 | 2026-11-05 | 26 d | mergeable | maintainers | no response; k0kubun merged #582 2026-11-25 |
| [ruby/ruby-bench#570](https://github.com/ruby/ruby-bench/pull/570) | RB570 | 2026-11-05 | 26 d | mergeable | maintainers | no response |
| [ruby/ruby-bench#571](https://github.com/ruby/ruby-bench/pull/571) | RB571 | 2026-11-05 | 26 d | mergeable | maintainers | no response |
| [tzinfo/tzinfo#175](https://github.com/tzinfo/tzinfo/pull/175) | TZ1 | 2026-11-05 | 26 d | mergeable | maintainers | no response |
| [ruby/ruby-bench#574](https://github.com/ruby/ruby-bench/pull/574) | RB-PV | 2026-11-06 | 25 d | mergeable | maintainers | no response |
| [ruby/ruby-bench#575](https://github.com/ruby/ruby-bench/pull/575) | RBW1 | 2026-11-06 | 25 d | mergeable | maintainers | no response |
| [ruby/ruby#19912](https://github.com/ruby/ruby/pull/19912) | ZS1 | 2026-11-15 | 16 d | mergeable | XrXr | reworked and master merged 2026-12-25; his changes request of 2026-12-08 still shows, three inline threads of 2026-12-07 are answered only in the comment of 2026-12-08 |
| [rack/rack#2557](https://github.com/rack/rack/pull/2557) | RK3 | 2026-11-18 | 13 d | mergeable | jeremyevans | his 2026-11-30 inline request (`Rack.private_constant :Unescape`) done in e348e55 the same day; the red jobs fail the same way on rack main |
| [rmosolgo/graphql-ruby#5908](https://github.com/rmosolgo/graphql-ruby/pull/5908) | GQ1 | 2026-11-18 | 13 d | mergeable | maintainers | no response; #5909 (another author) merged 2026-11-23 |
| [coorasse/cancancan#941](https://github.com/coorasse/cancancan/pull/941) | CC1 | 2026-11-25 | 6 d | mergeable | maintainers | no response |
| [ruby/ruby#20261](https://github.com/ruby/ruby/pull/20261) | BT1 | 2026-11-27 | 4 d | mergeable | nobu | his NUL question (2026-11-30) answered the same day |
| [ruby/uri#276](https://github.com/ruby/uri/pull/276) | UR1 | 2026-11-27 | 4 d | mergeable | maintainers | no response |
| [ruby/ruby#20267](https://github.com/ruby/ruby/pull/20267) | URF1 | 2026-11-27 | 4 d | mergeable | shugo | no response |
| [ruby/ruby#20945](https://github.com/ruby/ruby/pull/20945) | RUC1 | 2026-12-19 | 0 d | mergeable | shugo | opened 2026-12-19 (Thomas's standing approval of 12-18, Astra approved); same block of `resolve_refined_method` as #20267 |
| [Shopify/rubydex#1111](https://github.com/Shopify/rubydex/pull/1111) | RDX1 | 2026-11-30 | 1 d | mergeable | maintainers | head updated 2026-12-29 onto current main; no response; nothing new goes to rubydex until one is answered (DECISIONS) |
| [Shopify/rubydex#1112](https://github.com/Shopify/rubydex/pull/1112) | RDX2 | 2026-11-30 | 1 d | mergeable | maintainers | head updated 2026-12-29 onto current main; no response |
| [Shopify/rubydex#1113](https://github.com/Shopify/rubydex/pull/1113) | RDX3 | 2026-11-30 | 1 d | mergeable | maintainers | head updated 2026-12-29 onto current main; no response |
| [Shopify/rubydex#1115](https://github.com/Shopify/rubydex/pull/1115) | RDX5 | 2026-11-30 | 1 d | mergeable | maintainers | no response |
| [Shopify/rubydex#1116](https://github.com/Shopify/rubydex/pull/1116) | RDX8 | 2026-11-30 | 1 d | mergeable | maintainers | head updated 2026-12-29 onto current main; no response |
| [Shopify/rubydex#1118](https://github.com/Shopify/rubydex/pull/1118) | RDX7 | 2026-11-30 | 1 d | mergeable | maintainers | head updated 2026-12-29 onto current main; no response |
| [Shopify/rubydex#1119](https://github.com/Shopify/rubydex/pull/1119) | RDX9 | 2026-11-30 | 1 d | mergeable | maintainers | head updated 2026-12-29 onto current main; no response |
| [Shopify/rubydex#1134](https://github.com/Shopify/rubydex/pull/1134) | RDX13 | 2026-12-29 | 0 d | mergeable | maintainers | opened 2026-12-29 at 7e11d475ab, an exception to the pacing rule (Thomas), Astra approved; text conflict with #1091 |
| [Shopify/rubydex#1135](https://github.com/Shopify/rubydex/pull/1135) | RDX14 | 2026-12-30 | 0 d | mergeable | maintainers | opened 2026-12-30 at 0a4f07ad6b (Thomas), Astra and Neon approved; the body states the precedence limits; text conflict with #1091 |
| [Shopify/rubydex#1136](https://github.com/Shopify/rubydex/pull/1136) | RDX16 | 2026-12-30 | 0 d | mergeable | maintainers | opened 2026-12-30 at 4470182dc6 (Thomas), Astra and Neon approved; fixes a process abort after an edit |
| [Shopify/rubydex#1137](https://github.com/Shopify/rubydex/pull/1137) | RDX15 | 2026-12-30 | 0 d | mergeable | maintainers | opened 2026-12-30 at a009932a69 (Thomas), Astra and Neon approved; stacked on #1134, rebase to its own commit once that merges |
| [basecamp/thruster#167](https://github.com/basecamp/thruster/pull/167) | — | 2026-11-30 | 1 d | mergeable | maintainers | no human response (Copilot review approved); queue item [THR167](../../bench/upstream/pr-queue/items/THR167.md) added 2026-12-01 (after-the-fact reviews, description corrected) |

### Issues (2026-12-01)

| Issue | Opened | State |
| --- | --- | --- |
| [skryukov/rails_vite#56](https://github.com/skryukov/rails_vite/issues/56) | 2026-10-20 | closed 2026-11-03 by thomasklemm |
| [ruby/prism#4297](https://github.com/ruby/prism/issues/4297) | 2026-10-21 | closed 2026-10-22 by kddnewton (ruby/prism#4298) |
| [Shopify/ruby#1095](https://github.com/Shopify/ruby/issues/1095) | 2026-11-03 | open |
| [Shopify/ruby#1099](https://github.com/Shopify/ruby/issues/1099) | 2026-11-03 | closed 2026-11-03 by thomasklemm |
| [ruby/rubygems#10017](https://github.com/ruby/rubygems/issues/10017) | 2026-11-03 | closed 2026-11-10 by hsbt (ruby/rubygems#10047) |
| [Shopify/ruby#1100](https://github.com/Shopify/ruby/issues/1100) | 2026-11-03 | closed 2026-11-05 by k0kubun |
| [Shopify/ruby#1101](https://github.com/Shopify/ruby/issues/1101) | 2026-11-03 | closed 2026-12-23 by tekknolagi |
| [rubycdp/ferrum#695](https://github.com/rubycdp/ferrum/issues/695) | 2026-11-03 | closed 2026-11-07 by route (rubycdp/ferrum#696) |
| [rubycdp/cuprite#359](https://github.com/rubycdp/cuprite/issues/359) | 2026-11-03 | closed 2026-11-08 by route (rubycdp/cuprite#360) |
| [rails/rails#59622](https://github.com/rails/rails/issues/59622) | 2026-11-04 | closed 2026-12-29 by thomasklemm (fixed by rails/rails#59530) |
| [ruby/net-http#362](https://github.com/ruby/net-http/issues/362) | 2026-11-04 | closed 2026-11-10 by hsbt (ruby/rubygems#10026) |
| [ruby/strscan#223](https://github.com/ruby/strscan/issues/223) | 2026-11-04 | closed 2026-12-11 by kou (ruby/strscan#234, "Raise for broken or incompatible string at non-character boundary") |
| [scenic-views/scenic#466](https://github.com/scenic-views/scenic/issues/466) | 2026-11-04 | closed 2026-12-17 by calebhearth (no comment) |
| [roidrage/lograge#407](https://github.com/roidrage/lograge/issues/407) | 2026-11-04 | closed 2026-11-14 by johnnagro |
| [shioyama/mobility#692](https://github.com/shioyama/mobility/issues/692) | 2026-11-05 | open |
| [chaadow/active_record-acts_as#61](https://github.com/chaadow/active_record-acts_as/issues/61) | 2026-11-05 | open |
| [ClosureTree/with_advisory_lock#149](https://github.com/ClosureTree/with_advisory_lock/issues/149) | 2026-11-05 | closed 2026-12-24 by seuros (fixed by #150, released in 8.0.0) |
| [marcoroth/herb#2892](https://github.com/marcoroth/herb/issues/2892) | 2026-11-06 | closed 2026-12-16 by marcoroth (no comment) |
| [Shopify/ruby#1128](https://github.com/Shopify/ruby/issues/1128) | 2026-11-15 | closed 2026-11-25 by k0kubun (ruby/ruby#19976) |
| [Shopify/ruby#1131](https://github.com/Shopify/ruby/issues/1131) | 2026-11-17 | closed 2026-12-23 by XrXr (fixed since ruby/ruby 2b3ac02897) |
| [Shopify/ruby#1133](https://github.com/Shopify/ruby/issues/1133) | 2026-11-25 | open |
| [Shopify/rubydex#1117](https://github.com/Shopify/rubydex/issues/1117) | 2026-11-30 | open |
| [rails/rails#61155](https://github.com/rails/rails/issues/61155) | 2026-12-29 | closed by us 2027-01-01; fixed on main by 61210 (HOL2) |
| [rails/rails#61375](https://github.com/rails/rails/issues/61375) | 2027-01-01 | fixed 2027-01-02 by 61389 (Lebyy). A scope that reads the link's columns still raises when the link is loaded first; posted there ([probe](../../bench/upstream/hol2/limited_link_probe.rb)) |

## Counts (2026-11-27)

Superseded by [Counts (2026-12-01)](#counts-2026-12-01); kept as it was.

Every pull request by `thomasklemm` outside `argos-ri/argos` and his own repositories, read on 2026-11-27 at 19:11 UTC
through GraphQL search (641 PRs, paginated; [Lowrail-era list](data/contributions-2026-11-27.tsv)):

```sh
gh api graphql -f q='author:thomasklemm is:pr -repo:argos-ri/argos -user:thomasklemm' -f query='
  query($q: String!, $c: String) { search(query: $q, type: ISSUE, first: 50, after: $c) {
    pageInfo { hasNextPage endCursor }
    nodes { ... on PullRequest { repository { nameWithOwner } number title state isDraft createdAt mergedAt closedAt } } } }'
```

**What counts** (Thomas, 2026-11-27): every PR created on or after 2026-10-19, Lowrail's first commit, in an
open-source repository is Lowrail work, and every one of them has an entry in this ledger. Left out: `roundhouse-rb/*`
(Roundhouse, its own project: 44 PRs since 2026-10-19, 37 merged, 7 closed; see [Roundhouse](contributions.md#roundhouse)),
`argos-ri/*` and `thomasklemm/*`. fables-tales/rubyfmt (7), matz/spinel (6) and roundhouse-rb/once-campfire (3) stay
out: all 16 were created between 2026-05-10 and 2026-10-06, before Lowrail, and are Roundhouse and Spinel compiler work
(formatter fixes, Spinel type inference, the Roundhouse preview stack of Campfire). The older Campfire PRs from
2026-10-05 to 10-09 are listed under [Campfire maintenance](contributions.md#campfire-maintenance) but not counted. PRs created before
2026-10-19 are not in the ledger. Merged means GitHub's `mergedAt`; ankane/blind_index#62 counts as closed although
its change landed as ankane's commit. Draft is an open draft; Open is open and ready.

**All time, rails/rails:** 93 merged (92 since 2026-10-19 plus #7260 from 2012), 2 open, 26 closed unmerged; 21 of
them merged on 2026-11-26, 7 on 2026-11-27 and 1 on 2026-11-28. ruby/ruby has no PR from before 2026-10-19.

**Since 2026-10-19:** 243 PRs in 42 repositories: 142 merged, 48 open, 0 drafts, 53 closed (read again 2026-11-28 15:00 UTC with the query above plus `created:>=2026-10-19`; the table and the numbers below it come from that read, the text after it is the 2026-11-27 19:11 UTC account; hashie/hashie#659 merged at 19:28 UTC, after the 19:11 read; rechecked at 19:33 UTC). Since the 13:00 UTC count:
rails/rails#60008 (SQ37), #60013 (AM4), #59662 (OP8), #60007 (SP1), #59671 (E2), #60006 (ATF1) and #60020 (L3) merged;
#60005 (UG82D), #60016 (L6), #60017 (TSP1) and ruby/ruby-bench#579 (RBCG1) closed unmerged; freerange/mocha#809 (MO1),
sferik/duel-ruby#9 (DUEL2), rails/rails#60013, #60016, #60017, #60020 and ruby/ruby#20261 (BT1) opened; the five drafts
(ruby/ruby#20169 and #20208, coorasse/cancancan#941, hashie/hashie#659, inertiajs/inertia-rails#449) were marked
ready. Also closed today, before Lowrail and not counted: kane50613/takumi#1973 (2026-10-15; #1974 stays open),
aws/aws-sdk-ruby#3041 and croaky/recipient_interceptor#8. ruby/rubygems#10017 is an issue, not a PR.

| Repository | Opened | Merged | Open | Draft | Closed |
| --- | ---: | ---: | ---: | ---: | ---: |
| rails/rails | 120 | 92 | 2 | 0 | 26 |
| ruby/ruby | 46 | 17 | 10 | 0 | 19 |
| ruby/ruby-bench | 12 | 5 | 5 | 0 | 2 |
| inertiajs/inertia-rails | 7 | 6 | 1 | 0 | 0 |
| hashie/hashie | 5 | 5 | 0 | 0 | 0 |
| rmosolgo/graphql-ruby | 4 | 3 | 1 | 0 | 0 |
| ruby-i18n/i18n | 4 | 0 | 4 | 0 | 0 |
| sparklemotion/sqlite3-ruby | 4 | 2 | 2 | 0 | 0 |
| rubocop/rubocop-performance | 3 | 0 | 3 | 0 | 0 |
| activerecord-hackery/ransack | 2 | 2 | 0 | 0 | 0 |
| basecamp/once-campfire | 2 | 0 | 1 | 0 | 1 |
| rack/rack | 2 | 0 | 2 | 0 | 0 |
| rubycdp/ferrum | 2 | 1 | 0 | 0 | 1 |
| tzinfo/tzinfo | 2 | 0 | 2 | 0 | 0 |
| ClosureTree/with_advisory_lock | 1 | 0 | 1 | 0 | 0 |
| IAPark/tiktoken_ruby | 1 | 0 | 0 | 0 | 1 |
| MiniProfiler/rack-mini-profiler | 1 | 0 | 1 | 0 | 0 |
| PostHog/posthog-ruby | 1 | 0 | 1 | 0 | 0 |
| Shopify/tapioca | 1 | 0 | 1 | 0 | 0 |
| ankane/blind_index | 1 | 0 | 0 | 0 | 1 |
| cabo/cbor-ruby | 1 | 0 | 0 | 0 | 1 |
| caxlsx/caxlsx | 1 | 1 | 0 | 0 | 0 |
| coorasse/cancancan | 1 | 0 | 1 | 0 | 0 |
| discourse/discourse | 1 | 0 | 1 | 0 | 0 |
| freerange/mocha | 1 | 0 | 1 | 0 | 0 |
| getlago/lago-expression | 1 | 0 | 1 | 0 | 0 |
| mperham/connection_pool | 1 | 1 | 0 | 0 | 0 |
| pond/scimitar | 1 | 0 | 0 | 0 | 1 |
| rails/importmap-rails | 1 | 0 | 1 | 0 | 0 |
| rails/propshaft | 1 | 0 | 1 | 0 | 0 |
| rails/solid_cable | 1 | 0 | 1 | 0 | 0 |
| rubocop/rubocop-rails | 1 | 1 | 0 | 0 | 0 |
| ruby/bigdecimal | 1 | 1 | 0 | 0 | 0 |
| ruby/date | 1 | 1 | 0 | 0 | 0 |
| ruby/prism | 1 | 1 | 0 | 0 | 0 |
| ruby/uri | 1 | 0 | 1 | 0 | 0 |
| rubycdp/cuprite | 1 | 1 | 0 | 0 | 0 |
| sferik/duel-ruby | 1 | 0 | 1 | 0 | 0 |
| skryukov/rails_vite | 1 | 1 | 0 | 0 | 0 |
| sparklemotion/nokogiri | 1 | 0 | 1 | 0 | 0 |
| trailblazer/cells-rails | 1 | 0 | 1 | 0 | 0 |
| whomwah/rqrcode_core | 1 | 1 | 0 | 0 | 0 |
| **42 repositories** | **243** | **142** | **48** | **0** | **53** |

**Reconciled on 2026-11-27** against this ledger, the PR queue (`script/pr-queue sync` and `status`) and
[contributions-index.json](contributions-index.json):

* Missing from the ledger, added: rails/rails#60005 (UG82D), #60006 (ATF1) and #60007 (SP1), opened today;
  PostHog/posthog-ruby#395 (PHR1); basecamp/once-campfire#417 (only named in a Campfire paragraph); rubycdp/cuprite#360
  (left out before as Argos work; by the createdAt rule it is Lowrail-era work in an open-source repository).
* Wrong section: rails/rails#59569 and #59574 merged (2026-11-26 and 11-25) but sat under Open; rails/rails#59734
  closed 2026-11-25 and pond/scimitar#172 closed today (superseded by our merged #59661), both under Open; moved.
* Closed in favour of a maintainer's PR, recorded under [Closed](contributions.md#closed): rails/rails#59675 → rafaelfranca's #59995,
  #59667 → #50312 (seanpdoyle), ruby/ruby#19899 → byroot's #19905, #19661 → #19703, #19555 → #19617, #19478 → #19488,
  cabo/cbor-ruby#43 → nobu's #31, IAPark/tiktoken_ruby#132 → Dependabot's #130, ruby/ruby-bench#572 → our #571.
* Queue: item CC1 named `CanCanCommunity/cancancan`, so `status` reported #941 as no longer open; GitHub has it as
  `coorasse/cancancan#941` (open draft). Fixed; every other item with a PR matches GitHub after `sync`.
* contributions-index.json (2026-11-25) listed 17 merged rails/rails PRs as open and lacked 16 PRs; regenerated.

### Open upstream (2026-11-27, 19:11 UTC)

Superseded by [Open upstream (2026-12-01)](#open-upstream-2026-12-01-0657-utc); kept as it was.

43 open PRs, all ready, none a draft (hashie/hashie#659 merged 19:28 UTC); each PR's head matches its queue item. Every open PR now waits on its
maintainers: none waits on a step of ours or Thomas's, and no maintainer comment or review thread is unanswered
(GraphQL `reviewThreads`, 19:15 UTC). "Waits on" names the maintainer who last acted (approved, asked or promised a
review), otherwise "maintainers". Age in days since opening.

| PR | Opened | Age | Waits on | Status |
| --- | --- | ---: | --- | --- |
| [Shopify/tapioca#2748](https://github.com/Shopify/tapioca/pull/2748) | 2026-10-20 | 38 d | maintainers | no response |
| [rails/importmap-rails#336](https://github.com/rails/importmap-rails/pull/336) | 2026-10-22 | 36 d | maintainers | no response; CI green on the head (45 checks, 2026-11-18) |
| [rubocop/rubocop-performance#550](https://github.com/rubocop/rubocop-performance/pull/550) | 2026-10-22 | 36 d | maintainers | no response (repo at its cap) |
| [rubocop/rubocop-performance#551](https://github.com/rubocop/rubocop-performance/pull/551) | 2026-10-22 | 36 d | maintainers | no response (repo at its cap) |
| [rubocop/rubocop-performance#552](https://github.com/rubocop/rubocop-performance/pull/552) | 2026-10-22 | 36 d | maintainers | no response (repo at its cap) |
| [ruby/ruby#19487](https://github.com/ruby/ruby/pull/19487) | 2026-10-22 | 36 d | k0kubun | approved 2026-10-22, not merged |
| [ruby/ruby#19492](https://github.com/ruby/ruby/pull/19492) | 2026-10-22 | 36 d | k0kubun | approved 2026-10-22, not merged; the red Windows 11-arm jobs are not from this change |
| [tzinfo/tzinfo#171](https://github.com/tzinfo/tzinfo/pull/171) | 2026-10-22 | 36 d | maintainers | no response (repo at its cap) |
| [basecamp/once-campfire#417](https://github.com/basecamp/once-campfire/pull/417) | 2026-10-26 | 32 d | maintainers | no response; stacked on #346 (pre-Lowrail, open) |
| [ruby/ruby#19659](https://github.com/ruby/ruby/pull/19659) | 2026-11-02 | 25 d | XrXr | his 2026-11-24 changes request answered with the redesign 2026-11-25, rebased 2026-11-26; the request still shows |
| [MiniProfiler/rack-mini-profiler#670](https://github.com/MiniProfiler/rack-mini-profiler/pull/670) | 2026-11-03 | 24 d | maintainers | no response |
| [getlago/lago-expression#91](https://github.com/getlago/lago-expression/pull/91) | 2026-11-03 | 24 d | maintainers | no response |
| [rails/propshaft#289](https://github.com/rails/propshaft/pull/289) | 2026-11-03 | 24 d | maintainers | no response |
| [rails/rails#59565](https://github.com/rails/rails/pull/59565) | 2026-11-03 | 24 d | maintainers | no response; our only open rails/rails PR |
| [ruby-i18n/i18n#763](https://github.com/ruby-i18n/i18n/pull/763) | 2026-11-03 | 24 d | maintainers | no response (repo at its cap) |
| [ruby-i18n/i18n#764](https://github.com/ruby-i18n/i18n/pull/764) | 2026-11-03 | 24 d | maintainers | no response (repo at its cap) |
| [ruby-i18n/i18n#765](https://github.com/ruby-i18n/i18n/pull/765) | 2026-11-03 | 24 d | maintainers | no response (repo at its cap) |
| [ruby-i18n/i18n#766](https://github.com/ruby-i18n/i18n/pull/766) | 2026-11-03 | 24 d | maintainers | no response (repo at its cap) |
| [ruby/ruby#19681](https://github.com/ruby/ruby/pull/19681) | 2026-11-03 | 24 d | k0kubun | his lobsters question (2026-11-25) answered the same day |
| [rack/rack#2550](https://github.com/rack/rack/pull/2550) | 2026-11-04 | 23 d | jeremyevans | approved 2026-11-04, not merged |
| [sparklemotion/nokogiri#3759](https://github.com/sparklemotion/nokogiri/pull/3759) | 2026-11-04 | 23 d | flavorjones | "I'll review today or tomorrow" (2026-11-05) |
| [discourse/discourse#45658](https://github.com/discourse/discourse/pull/45658) | 2026-11-05 | 22 d | maintainers | no response; one red plugins system job |
| [ruby/ruby-bench#569](https://github.com/ruby/ruby-bench/pull/569) | 2026-11-05 | 22 d | maintainers | no response |
| [ruby/ruby-bench#570](https://github.com/ruby/ruby-bench/pull/570) | 2026-11-05 | 22 d | maintainers | no response |
| [ruby/ruby-bench#571](https://github.com/ruby/ruby-bench/pull/571) | 2026-11-05 | 22 d | maintainers | no response |
| [trailblazer/cells-rails#75](https://github.com/trailblazer/cells-rails/pull/75) | 2026-11-05 | 22 d | apotonick | his question answered 2026-11-05; red jobs are dependency drift; gem barely maintained |
| [tzinfo/tzinfo#175](https://github.com/tzinfo/tzinfo/pull/175) | 2026-11-05 | 22 d | maintainers | no response (repo at its cap) |
| [ruby/ruby-bench#574](https://github.com/ruby/ruby-bench/pull/574) | 2026-11-06 | 21 d | maintainers | no response |
| [ruby/ruby-bench#575](https://github.com/ruby/ruby-bench/pull/575) | 2026-11-06 | 21 d | maintainers | no response |
| [ruby/ruby#19912](https://github.com/ruby/ruby/pull/19912) | 2026-11-15 | 12 d | k0kubun, XrXr | approved by k0kubun 2026-11-25; XrXr's 2026-11-24 changes request still shows |
| [rack/rack#2557](https://github.com/rack/rack/pull/2557) | 2026-11-18 | 9 d | jeremyevans | approved 2026-11-26; our follow-up commit (standalone `Rack::Unescape`, head `e3d53cfdb2`) pushed 2026-11-27 13:27 UTC |
| [rmosolgo/graphql-ruby#5908](https://github.com/rmosolgo/graphql-ruby/pull/5908) | 2026-11-18 | 9 d | maintainers | no response |
| [coorasse/cancancan#941](https://github.com/coorasse/cancancan/pull/941) | 2026-11-25 | 2 d | maintainers | marked ready 2026-11-27 13:44 UTC; workflow runs wait for approval |
| [PostHog/posthog-ruby#395](https://github.com/PostHog/posthog-ruby/pull/395) | 2026-11-26 | 1 d | maintainers | no response |
| [inertiajs/inertia-rails#449](https://github.com/inertiajs/inertia-rails/pull/449) | 2026-11-26 | 1 d | maintainers | marked ready 2026-11-27 13:50 UTC; CI green |
| [ruby/ruby#20208](https://github.com/ruby/ruby/pull/20208) | 2026-11-26 | 1 d | maintainers | marked ready 2026-11-27 13:30 UTC; CI green |
| [ruby/ruby#20261](https://github.com/ruby/ruby/pull/20261) | 2026-11-27 | 3 d | nobu | his NUL question (2026-11-30) answered the same day; head `54c940128e` and body updated |
| [sferik/duel-ruby#9](https://github.com/sferik/duel-ruby/pull/9) | 2026-11-27 | 0 d | maintainers | opened 2026-11-27 13:04 UTC |
| [ruby/ruby#20267](https://github.com/ruby/ruby/pull/20267) | 2026-11-27 | 0 d | shugo | opened 2026-11-27, no Redmine ticket (Thomas) |
| [slack-ruby/slack-ruby-client#620](https://github.com/slack-ruby/slack-ruby-client/pull/620) | 2026-11-29 | 0 d | dblock | opened 2026-11-29 11:31 UTC (SRC1), ready; **merged 2026-11-29 12:09 UTC**; after the read above, the counts do not include it |


## Counts (2026-11-17)

Superseded by [Counts (2026-11-27)](#counts-2026-11-27); kept as it was.


Pull requests by `thomasklemm` created since 2026-05-01, read on 2026-11-17 at 22:45 UTC
([list](data/contributions-2026-11-17.tsv)):

```sh
gh api -X GET search/issues --paginate -f per_page=100 \
  -f q='author:thomasklemm type:pr -repo:argos-ri/argos -repo:roundhouse-rb/roundhouse -user:thomasklemm created:>=2026-05-01'
```

| Repository | Opened | Merged | Open | Closed |
| --- | ---: | ---: | ---: | ---: |
| rails/rails | 103 | 62 | 21 | 20 |
| ruby/ruby | 38 | 13 | 6 | 19 |
| 33 other repositories | 79 | 29 | 44 | 6 |

Left out as not Lowrail work: fables-tales/rubyfmt, matz/spinel and roundhouse-rb/once-campfire (16 PRs). Merged
means GitHub's `merged_at`; ankane/blind_index#62 counts as closed although its change landed as ankane's commit.

## Erklärungen für Thomas (November 2026)

### Erklärung für Thomas: K1 (2026-11-14, Census 9; gebaut, nicht geöffnet)

Nicht zu verwechseln mit dem Rack-K1 vom 2026-11-04 weiter unten. Belege, Messungen und Überschneidungen:
[bench/upstream/k1](../../bench/upstream/k1/README.md); Queue-Eintrag [K1](../../bench/upstream/pr-queue/items/K1.md).

**K1, `LazyIndexedAttributeSet#keys`.** Seit #59141 (tenderlove, gemergt 2026-11-11, unveröffentlicht) liefert
`row_keys` alle Namen der Indexes eines Attribut-Sets, und die enthalten schon jedes typisierte Attribut des Models.
`#keys` vereinigt trotzdem noch mit den Typ-Schlüsseln und den gebauten Namen, was immer dasselbe Ergebnis gibt, aber
zwei Arrays und einen zweiten Durchlauf kostet; `materialize` läuft die Typ-Schlüssel ein zweites Mal ab. Beides
fällt weg (+2/−15). `#keys` läuft bei jedem `changed?`, `inspect`, `serializable_hash` und dreimal pro `save`.
Bewiesen über alle Stellen, die Indexes bauen, 54 Probe-Fälle main gegen Fix und ein instrumentiertes main, das in
den vollen AM-, AR-SQLite- und AR-PostgreSQL-Suiten keine Abweichung fand. Einziger Unterschied: deklariert ein
`after_find` mitten im Ergebnis ein Attribut, wirft main einen `TypeError`, der Fix nicht. Bei 30 Spalten
(Interpreter): `changed?` −37 %, `serializable_hash` −35 %, `update!` −18 %, `find`+`save` −19 %, `dup` −5 %; Laden,
Reader und `#attributes` unverändert innerhalb des A/A. Kein offener PR deckt es ab. Empfehlung: kleiner Draft-PR für
tenderlove, sobald Thomas ihn freigibt; ein Kommentar im gemergten #59141 bräuchte ebenfalls Thomas' OK.

### Erklärung für Thomas: L3 (2026-11-14, Census 9; gebaut, nicht geöffnet)

Belege und Messungen: [bench/upstream/l3](../../bench/upstream/l3/README.md); Queue-Eintrag
[L3](../../bench/upstream/pr-queue/items/L3.md).

**L3, `attributes_for_database` und `attributes_before_type_cast`.** Seit #59141 (tenderlove, gemergt 2026-11-11,
unveröffentlicht) kopiert ein geladenes Attribut-Set bei jedem dieser Aufrufe alle Attribute in eine neue Zeile
(`IndexedRow::Mutable`) und macht erst daraus den Hash. `Marshal.dump` eines Records und der MessagePack-Cache-Coder
rufen `attributes_for_database` einmal pro Record auf. L3 baut beide Hashes direkt aus den Attributen, die das Set
ohnehin baut (+24, nur `attribute_set.rb`). Die naheliegende Variante, die Werte wie czjs `to_hash` direkt aus der
Rohzeile zu lesen, ist nicht exakt: verschlüsselte Attribute bekämen bei jedem Dump ein neues Chiffrat, und
`accessed_fields` ändert sich. Eine Differential-Probe (17 Szenarien × 12 Abläufe, Marshal- und MessagePack-Payloads
von 8.1 und main, SQLite und PostgreSQL) gibt byte-gleiche Ausgabe wie main. Interpreter: `Marshal.dump` −15 %,
MessagePack −25 bis −28 %, `attributes_before_type_cast` −43 bis −53 %, über 6 bis 300 Spalten. Das holt 60–70 % des
Rückstands gegenüber 8.1 auf, nicht alles. Kein offener PR berührt die Stelle. Nebenbei gefunden: Records, die 8.1 im
6.1-Format gedumpt hat, lassen sich auf main nicht laden oder speichern (eigener Vorschlag, nicht Teil von L3).
Empfehlung: wie K1 als kleiner PR oder Hinweis an tenderlove, sobald Thomas ihn freigibt.

### Erklärung für Thomas: VB1 (2026-11-14, ZJIT-Lead 7c; gebaut, nicht geöffnet)

Belege und Messungen: [bench/upstream/vb1](../../bench/upstream/vb1/README.md); Queue-Eintrag
[VB1](../../bench/upstream/pr-queue/items/VB1.md).

**VB1, Symbol-Blöcke in `LazyIndexedAttributeSet`.** Seit #59141 übergibt der erste Lesezugriff auf jedes Attribut
eines geladenen Records `&:value!` an `cast_value`, und jedes `dup` eines Records läuft `map(&:deep_dup)`. YJIT und
ZJIT können einen Aufruf mit einem Symbol als Block-Argument nicht spezialisieren und machen daraus einen generischen
Send. VB1 schreibt die drei Stellen als Block-Literale (`{ |attribute| attribute.value! }`), +3/−3, gleiche Methoden zur
gleichen Zeit; eine Probe main gegen VB1 (SQLite und PostgreSQL) ist bis auf einen zusätzlichen Block-Frame in
Backtraces aus dem Block gleich. Bei 30 Spalten, 10 Records je einmal gelesen: Interpreter −2,5 %, YJIT −7,5 %, ZJIT
−20,6 %; `dup` −1,9 / −5,7 / −12,3 %; Request-Mix nach railsbench unter ZJIT −0,6 %. Passt konfliktfrei zu K1 und L3.
Empfehlung: wie K1 als kleiner PR für tenderlove, sobald Thomas ihn freigibt.

### Erklärung für Thomas: K6 (2026-11-14, Census 9; gebaut, nicht geöffnet)

Belege und Messungen: [bench/upstream/k6](../../bench/upstream/k6/README.md); Queue-Eintrag
[K6](../../bench/upstream/pr-queue/items/K6.md).

**K6, `button_to` mit `params:`.** Seit #50312 (seanpdoyle, gemergt 2026-11-07, unveröffentlicht) baut `button_to`
auf `form_tag` auf und rendert jeden Eintrag aus `params:` mit `hidden_field_tag`. Das geht über `text_field_tag`,
berechnet mit `sanitize_to_id` eine `id`, die `id: nil` gleich wieder streicht, und baut die Optionen pro Feld
zweimal um. K6 schreibt jedes Feld wieder direkt mit `tag`, genau wie #50312s eigene `token_tag` und `method_tag`
und wie `button_to` in 8.1 (+3/−1 und ein Test). Die Ausgabe ist gleich: 5.760 Fälle aus Census 9 und 1.544 neue
(seltsame Schlüssel und Werte, Verschachtelung, Escaping, `html_safe?`, Templates) liefern byte-gleiche Ausgabe wie
main. Einziger Unterschied: Wer `hidden_field_tag` in seiner App überschreibt, sieht die Felder von `button_to` nicht
mehr, wie in 8.1. Interpreter: 20 Params −29 % (fast wieder auf dem Stand vor #50312), 200 bis 5.000 Params −31 %;
1-MB-Werte unverändert. Der neue Test deckt `remove_hidden_field_autocomplete` ab, das `button_to` jetzt selbst
liest und das bisher kein Test prüfte. Empfehlung: kleiner PR als Follow-up zu #50312, sobald Thomas ihn freigibt.

### Erklärung für Thomas: L6 (2026-11-14, Census 9, Lead 6; gebaut, nicht geöffnet)

Belege: [Census 9, Lead 6](rails-main-census-9.md#lead-6-update-and-table-width); Queue-Eintrag
[L6](../../bench/upstream/pr-queue/items/L6.md).

**Zuordnung.** Dass `update!` schon vor #59141 mit der Tabellenbreite teurer wird, geht auf einen einzigen Commit
zurück: a19ef01cb3 aus tenderloves #59083 (gemergt 2026-10-15). Seitdem bleibt ein gespeicherter Record im
`LazyAttributeSet`. Dessen `keys` vereinigt bei jedem Aufruf drei Arrays per `|` und hasht dabei jeden Spaltennamen;
ein `save` ruft `keys` dreimal auf. K1 entfernt genau diese Vereinigung. Was nach K1 bleibt, sind etwa +10 % bei
jeder Breite: die By-Name-Helfer aus #59141 (`index_for_name`, `lookup`) in `#keys` und `#[]`.

**L6** (+4/−4) schreibt diese Helfer in den beiden Methoden direkt aus. Es liest dieselben Instanzvariablen an
denselben Stellen und ist damit exakt. Auf main gemessen: `update!` −1,8 % / −3,8 % / −5,8 % / −7,0 % bei
6/30/100/300 Spalten. Zusammen mit K1 liegt `update!` bei 300 Spalten 1,8 % unter 8.1; bei 30 Spalten bleiben +4,6 %,
die nicht von der Breite abhängen. L6 kollidiert mit K1 nur textuell in `#keys`. Es fehlen noch ZJIT auf Ruby master
und die Reviews.

### Erklärung für Thomas: ZM1 (2026-11-05, App-Suite-Runde Zammad; fertig, nicht geöffnet)

Ergebnisse und alle anderen Befunde: [app-suites](app-suites.md#zammad).

**ZM1, `build_bind_attribute` mit Spaltennamen.** Die private Methode, die aus einem Wert einen Bind-Parameter baut, nimmt seit #58479 statt eines Spaltennamens ein Arel-Attribut. Zammad ruft sie bei jeder Benutzersuche nach Login mit `:login` auf, authlogic 6.6.1 und Mastodon mit einem String; auf main gibt das einen `NoMethodError`, bei Zammad scheitern so 2.498 Specs. Der Fix nimmt einen String oder ein Symbol wieder an, warnt, dass das in Rails 9.0 wegfällt, und baut genau den Bind wie 8.1: Name wie übergeben, Typ der Tabelle für diesen Namen. Für Arel-Attribute kommt eine `is_a?`-Prüfung dazu, etwa 300 Instruktionen pro Prädikat (1,2 %).

### Erklärung für Thomas: PM1–PM3 (2026-11-05, Performance-Runde auf main; fertig, nicht geöffnet)

Ergebnisse, Messungen und verworfene Ansätze: [perf-round-main](perf-round-main.md).

**PM1, QueryIntent.** Jede Abfrage legt ein QueryIntent an, das auf Ruby master mit 31 Instanzvariablen in einem 512-Byte-Slot landet, weil es dort keinen 320-Byte-Slot mehr gibt. Zwei Felder (Session, Mutex) braucht nur eine Abfrage, die im Hintergrund läuft; sie liegen jetzt in einem kleinen Objekt, das erst beim Einplanen entsteht. Damit passen alle Intents in 256 Bytes, auch nach einem `load_async`: etwa 0,9 % weniger Heap-Bytes pro ruby-bench-Iteration.

**PM2, `tag_options`.** Seit dem Sicherheitsfix für leere Attributnamen prüft Rails jeden Schlüssel zweimal mit `blank?`, bei String-Schlüsseln zweimal dasselbe. Jetzt fällt nur die zweite Prüfung weg, wenn `to_s` den Schlüssel selbst zurückgibt; sonst ist alles wie auf main. Drei frühere Varianten fielen in den Reviews (zuletzt bei Sol) durch, weil sie Aufrufe übersprangen, die main macht; die Fälle sind jetzt getestet. Gut 2 % pro Tag-Aufruf mit String-Schlüsseln, bei Symbols nichts mehr.

**PM3, LogSubscriber.** `emit` und `consumes?` holten den Logger zweimal; jetzt einmal. 16 % pro `consumes?`-Aufruf, der bei jedem strukturierten Event läuft.

### Erklärung für Thomas: AR-4 (2026-11-04, API-Audit; fertig, nicht geöffnet)

**AR-4, `where!`/`having!` mit Bind-Werten.** Seit gestern (#59579, kamipo) nehmen `where!` und `having!` die Bind-Werte als ein Array statt als `*rest`; wer die Bang-Methoden direkt mit Werten aufruft, bekommt auf main einen `NoMethodError` oder `ArgumentError`, und bei benannten Binds wie in Discourse (`where!("url ILIKE :url", url: ...)`) bleibt `:url` im SQL stehen, und PostgreSQL bricht die Abfrage mit einem Syntaxfehler ab. Der Fix stellt die alten Signaturen und das Splatten in `merge(where: [...])` her, wie in 8.1; nur der eingefrorene Default bleibt, und Gems wie mobility, die `where!` überschreiben, sehen die Argumente wieder wie in 8.1. Kosten: ein Array pro `where`-Aufruf mehr als main, also genau so viel wie vor gestern.

### Erklärungen für Thomas: E1–E4, E2b und G1 (2026-11-04, Ecosystem-Tests; E1 als #59623 geschlossen, durch G1 ersetzt; G1 geöffnet als ransack#1792, E3 als #59628)

Ergebnisse aller 24 Suites, Ursachen und Leads: [ecosystem-tests](ecosystem-tests.md).

**E1, fehlendes `require` (ersetzt).** `WeakSet` liegt seit 3c77803ec0 in einer eigenen Datei, die nur per Autoload aus `active_support.rb` kommt. skipkayhil hat #59623 geschlossen: Wer Core-Extensions einzeln lädt, muss vorher `active_support` laden, das ist der dokumentierte Vertrag. 

**G1, ransack.** Deshalb gehört der Fix zu ransack: `lib/ransack.rb` lädt jetzt `active_support` vor `active_support/core_ext`. Damit lädt ransack auf Rails main wieder, und auf 8-1-stable und 8.1.0 ändert sich nichts.

**E2, Groß-/Kleinschreibung bei SQLite.** Seit 2cb3daba96 liest Rails das Schema vieler Tabellen in einer Abfrage, vergleicht die Namen dabei aber exakt; SQLite selbst ignoriert bei Namen die ASCII-Schreibweise. Mit `COLLATE NOCASE` und Zeilen pro angefragtem Namen findet `widgets` wieder die Tabelle `Widgets`. `Ärger` und `ärger` bleiben zwei Tabellen, wie in SQLite.

**E2b, temporäre Tabellen.** Dieselbe Abfrage listet eine temporäre Tabelle und die gleichnamige permanente, und beide Zeilen lösen auf die temporäre auf. So kommen Spalten und Indizes doppelt zurück, und der Primärschlüssel wird zusammengesetzt. Jetzt verdeckt eine temporäre Tabelle oder View die permanente, wie bei SQLite selbst; temporäre Indizes und Trigger verdecken nichts, und auch die Collation kommt aus dem CREATE-Statement der temporären Tabelle.

**E3, `colorize_logging`.** aebcb61520 hat den Klassen-Accessor von `LogSubscriber` ohne Deprecation entfernt. awesome_print 1.9.2 liest ihn beim Laden, deshalb bootet z. B. administrate nicht mehr. Er kommt als veralteter Delegator auf `ActiveSupport.colorize_logging` zurück und warnt bis zur Entfernung in Rails 9.0.

**E4, minitest-Untergrenze.** 23420be739 nutzt `refute_pattern`, das es erst ab minitest 5.18 gibt, aber das Gemspec erlaubt noch 5.1. Die ehrliche Untergrenze `>= 5.18` lässt Bundler den Konflikt melden, statt dass `active_support/test_case` mit einem NameError abbricht.

### Erklärungen für Thomas: AP-1 und AP-2 (2026-11-04, Action Pack; geöffnet als #59619 und #59620)

Aufzeichnung, Belege und Reviews: [actionpack-request-path](actionpack-request-path.md).

**AP-1, Routen-Format (#59619).** Wenn Rails einen Pfad wie `post_path(post)` erzeugt, hängt es die Teile der Route
einzeln an einen String an, und der Parser liefert für `/posts/:id` die Stücke `"/"`, `"posts"`, `"/"` getrennt. Jetzt
werden benachbarte feste Stücke einmal beim Laden der Routen zu `"/posts/"` zusammengefügt. Außerdem merkt sich das
Format die Parameter selbst statt ihrer Positionen und prüft sie mit `any?`; das alte `return` aus einem `each`-Block
legte jedes Mal ein Objekt an, wenn eine optionale Gruppe wie `(.:format)` wegfiel. Zusammen: etwa 8% weniger Zeit
pro `post_path`, ein Objekt weniger, gleiche URLs bis aufs Byte; das Bauen einer Route kostet etwa 2 µs mehr.

```ruby
["/", "posts", "/", :id]   # vorher: drei Strings anhängen, dann die id
["/posts/", :id]           # jetzt: einer, einmal beim Bauen der Route zusammengefügt
```

**AP-2, Renderer-Set (#59620).** Bei jedem `render` prüft Rails, ob eine Option wie `json:` gesetzt ist, und baut dafür
auf main seit #57830 (noch nicht released) jedes Mal ein neues Set aus den eigenen Renderern des Controllers und den
eingebauten. Fast jeder Controller hat keine eigenen, dann ist das neue Set nur eine Kopie der eingebauten; jetzt nimmt
Rails in diesem Fall direkt das eingebaute, eingefrorene Set. Einzige sichtbare Änderung: wer `_all_renderers`
überschreibt und `super.delete(:json)` aufruft, bekommt jetzt `FrozenError`.

```ruby
_renderers + Renderers.all                                     # vorher: bei jedem render ein neues Set
_renderers.empty? ? Renderers.all : _renderers + Renderers.all # jetzt (als if/else): Kopie nur, wenn nötig
```

#### AP-1 PR-Text (wie gepostet, nach der Überarbeitung)

Title: Join adjacent literals when building a route's path format

`Journey::Format` now joins each run of adjacent literals once, when the route is built, so generating `/posts/:id` appends `"/posts/"` instead of `"/"`, `"posts"` and `"/"`. It also keeps its parameters themselves instead of their indexes and checks them with `any?`: on main, returning from the `each` block allocated an object whenever an optional group like `(.:format)` was skipped. The unused `@children` is gone.

URLs generated from Rails-built routes are unchanged: the parser's literals are its ASCII `/` and `.` or slices of the route path, so the joined string has the same bytes and encoding. Hand-built `Format.new` arrays could notice the new internal `@parts` (mutating the input afterwards, mixed-encoding literals failing at construction, String subclasses normalised). Building a format costs about 19% more instructions (2 µs per route); formats retain less memory than before.

`post_path(post)` per call, Ruby 4.0.9:

| | main | this |
| --- | ---: | ---: |
| objects | 7 | 6 |
| interpreter | 4,336 ns, 34,472 instructions | 3,988 ns (−8.0%), 31,855 (−7.6%) |
| YJIT | 2,005 ns, 15,571 instructions | 1,880 ns (−6.2%), 14,840 (−4.7%) |

`posts_path` saves 6.1% / 5.9% of instructions; `root_path` (one literal) is unchanged. Measured with Lowrail, my research project ([record](https://github.com/thomasklemm/lowrail/blob/main/docs/upstream/actionpack-request-path.md#ap-1-join-adjacent-literals-when-building-a-routes-format)).

#### AP-2 PR-Text (wie gepostet)

Title: Don't build a Set of renderers on every render

When a controller has no local renderers, `_all_renderers` now returns `Renderers.all` itself instead of building `_renderers + Renderers.all`, an identical copy, on each render. Controllers with `use_renderers`, and their subclasses, still get the union with their renderers first.

#57830 worked toward Ractor safety by replacing the registry with a new frozen Set on every `add` and `remove`, so the result has the same renderers in the same order and stays a snapshot while it is iterated. One contract changes: on this path the internal method returns the shared frozen registry rather than a fresh Set, so an override calling `super.delete(:json)` would raise `FrozenError`. Rails only iterates the result, and the union is unreleased.

Per call in a controller without local renderers, Ruby 4.0.9:

| | main | this |
| --- | ---: | ---: |
| renderer check of a template render, interpreter / YJIT | 1,354 / 1,165 ns | 801 / 552 ns |
| `render json:`, interpreter / YJIT | 3,928 / 2,658 ns | 3,274 / 2,001 ns |
| objects, check / `render json:` | 3 / 9 | 2 / 8 |

Tests cover Base and API without local renderers, inherited local renderers, and renderers added or removed between renders. Measured with Lowrail, my research project ([record](https://github.com/thomasklemm/lowrail/blob/main/docs/upstream/actionpack-request-path.md#ap-2-no-set-union-on-every-render)).

### Erklärung für Thomas: AS-1 (2026-11-04, Active Storage; #59615 gemergt)

Messungen, Review, PR-Text und die abgelehnten Stellen: [background-census](background-census.md).

**AS-1, Dateiendung einmal lesen.** Jede `variant` eines Web-Bilds (PNG, JPEG, GIF) bestimmt ihr Standardformat in
`Representable#format`, und das fragte bis zu dreimal `filename.extension` ab; jeder Aufruf baut ein neues
`ActiveStorage::Filename` und bereinigt seit dem Security-Fix `0e6a6afe3c` den ganzen Namen neu (`encode`, `strip`,
`tr`). Jetzt steht die Endung einmal in einer lokalen Variablen; Marcel liest sie nur und das Ergebnis ist derselbe
String-Inhalt, deshalb wählt Rails mit der normalen Filename-Implementierung dasselbe Format, nur 22 Objekte und ein Drittel der
Instruktionen pro `variant` weniger.

```ruby
filename.extension.present? && Marcel::MimeType.for(extension: filename.extension) == content_type  # vorher: 3x bereinigen
extension = filename.extension                                                                     # jetzt: 1x
```

### Erklärungen für Thomas: N1 und H1 (2026-11-04, Active Support; geöffnet als #59613 und #59614)

PR-Texte, Messungen und Reviews: [as-request-paths](as-request-paths.md#pr-bodies-as-opened).

**N1, Notification-Handle ohne `Hash#map`.** Jedes `instrument` mit einem aktiven Subscriber (jede SQL-Abfrage, weil
Active Records Laufzeitzähler immer zuhört) baut in `build_handle` pro Subscriber-Gruppe ein Objekt, bisher mit
`groups.map`. Ein Hash hat kein eigenes `map`; das `map` aus Enumerable legt bei jedem Aufruf einen internen Block an
und ruft unseren Block über C auf. Jetzt füllt `each` mit `<<` ein leeres Array, wie `groups_for` direkt darüber:
dieselben Gruppen in derselben Reihenfolge, ein Objekt weniger und 5–11 % weniger Instruktionen pro Event; merken
würde es nur, wer das interne `groups_for` überschreibt und einen Hash mit eigenem `map` zurückgibt.

```ruby
groups = { TimedGroup => [sub] }
groups.map { |k, v| k.new(v) }                       # vorher: Enumerable#map, interner Block pro Aufruf
list = []; groups.each { |k, v| list << k.new(v) }   # jetzt: dasselbe Array, ohne den Umweg
```

**H1, `Hash#extract!` ohne `each_with_object`.** `stylesheet_link_tag` und `javascript_include_tag` holen bei jedem
Aufruf vier mögliche Optionen mit `extract!` aus den Optionen, meist ist keine davon gesetzt. `extract!` lief über
`each_with_object` aus Enumerable, mit demselben internen Block wie oben. Jetzt legt es ein leeres Ergebnis an, geht
die Schlüssel mit `each` durch und gibt das Ergebnis zurück; der Hash bekommt dieselben `has_key?`- und `delete`-Aufrufe, das
neue Ergebnis dieselben `[]=`-Aufrufe, in derselben Reihenfolge; nur Backtraces aus diesen Methoden haben einen Frame weniger.

```ruby
opts = { "media" => "all" }
%w[host].each_with_object({}) { |k, r| r[k] = opts.delete(k) if opts.key?(k) }  # vorher
r = {}; %w[host].each { |k| r[k] = opts.delete(k) if opts.key?(k) }; r          # jetzt: dasselbe {}
```

### Erklärungen für Thomas: I1 und IW (2026-11-04, Bugfixes; I1 geöffnet als #59609, IW als Lead geparkt)

Triage, Prüfungen und PR-Text: [rails-issue-fixes](rails-issue-fixes.md).

**I1, gruppierte Zählung über eine Subquery (rails/rails#48420).** Wer nach einer Spalte aus einer gejointen Subquery
oder CTE gruppiert, etwa `group("ranges.range").count`, bekommt seit Rails 7.0.5 die Schlüssel als rohe Strings
statt als Range, Date oder Boolean. Rails nimmt den Typ seitdem zuerst von der Gruppenspalte, und für eine Tabelle,
die das Schema nicht kennt, ist das nur der Platzhalter-Typ, der nichts umwandelt; jetzt nimmt Rails genau in diesem
Fall den Typ, den die Datenbank für das Ergebnis meldet, wie vor 7.0.5, und Spalten bekannter Tabellen behalten
ihren Typ.

```ruby
Booking.joins("JOIN (SELECT tsrange(...) AS range) ranges ON TRUE").group("ranges.range").count
# vorher: { "[\"2020-01-01 00:00:00\",\"2020-01-02 00:00:00\")" => 1 }
# jetzt:  { 2020-01-01 00:00:00 UTC...2020-01-02 00:00:00 UTC => 1 }
```

**IW, `index_with` auf Array-Unterklassen.** Seit byroots 2b88dc1995 (noch nicht released) baut `Array#index_with`
den Hash mit `Array#to_h`, das die gespeicherten Elemente direkt liest; eine Unterklasse, die `each` überschreibt,
bekommt deshalb andere Schlüssel als in 8.1. Der Fix schickt Unterklassen wieder über `each`, kostet aber bei jedem
normalen Array (also bei jeder Query) etwa 5% mehr Instruktionen, für einen Fall, den auch Rubys eigenes `map` oder
`to_h` nicht beachten; deshalb empfehle ich, ihn nicht zu öffnen.

```ruby
class Tens < Array; def each = super { |x| yield x * 10 }; end
Tens[1, 2].index_with { _1 }   # 8.1: {10=>10, 20=>20}, main: {1=>1, 2=>2}
Tens[1, 2].map { _1 }          # in beiden: [1, 2], Array-Methoden ignorieren das eigene each
```

### Erklärungen für Thomas: W2 und W3 (2026-11-04, fertig; PR-Erstellung gesperrt)

Aufzeichnung und PR-Texte: [ar-write-paths](ar-write-paths.md).

**W2, Zeitstempel beim Update.** Bei jedem `update` läuft die Methode, die `updated_at` setzt, zweimal: einmal vor
und einmal nach den `before_update`-Callbacks, damit auch Änderungen aus einem Callback einen frischen Zeitstempel
bekommen. Beim zweiten Durchlauf ist `updated_at` meist schon gesetzt, er schreibt also nichts, hat aber trotzdem
vorher die Uhrzeit geholt (und dafür die Datenbankverbindung nach ihrer Zeitzone gefragt). Jetzt wird die Zeit erst
geholt, wenn wirklich eine Spalte geschrieben wird; ein Update wird so etwa 1–1,5% billiger, und `updated_at` und
`updated_on` bekommen weiter dieselbe Zeit.

```ruby
current_time = current_time_from_proper_timezone      # vorher: immer, auch wenn nichts geschrieben wird
current_time ||= current_time_from_proper_timezone    # jetzt: erst vor dem ersten Schreiben
```

**W3, `SELECT posts.*` ohne Hilfs-Array.** Jede Abfrage, die alle Spalten lädt, baut `SELECT "posts".*` über
`arel.project(table[Arel.star])`. Weil `project` beliebig viele Argumente nimmt (`*projections`), legt Ruby bei jedem
Aufruf ein Array mit diesem einen Element an. Jetzt wird das Element direkt an die Liste gehängt; `project` hätte
damit ohnehin nichts weiter gemacht, weil es nur Strings und Symbole umwandelt. Ein Objekt weniger pro geladener
Relation, in allen 20 Apps.

```ruby
arel.project(table[Arel.star])        # vorher: [node] als Splat-Array, dann concat
arel.projections << table[Arel.star]  # jetzt: direkt angehängt
```

### Erklärung für Thomas: AR-1 (2026-11-04, nicht geöffnet)

Aufzeichnung und PR-Text: [ar-request-paths](ar-request-paths.md).

**AR-1, SQLite3: Type Map einmal pro Ergebnis.** Wenn der SQLite3-Adapter ein Abfrageergebnis baut, sucht er für
jede Spalte den Typ in der Type Map; die holt er sich über die Methode `type_map`, die jedes Mal prüft, ob in der
Datenbank-Config eine eigene `default_timezone` steht, und dann die Konstante liest (mit Zeitzone in der Config
sogar einen Hash baut und in einem `Concurrent::Map` nachschlägt). Das passierte für jede Spalte neu, obwohl immer
dieselbe Map herauskommt; jetzt wird sie einmal pro Ergebnis geholt. `Post.find` wird so etwa 2% billiger
(mit Zeitzone in `database.yml` 15–24%); anders sieht es nur ein Override von `type_map`, der seine eigenen
Aufrufe zählt.

```ruby
stmt.types.map { |t| type_map.lookup(t) }          # vorher: type_map bei jeder Spalte
result_type_map = type_map                          # jetzt: einmal pro Ergebnis
stmt.types.map { |t| result_type_map.lookup(t) }
```

### Erklärung für Thomas: TC-1 (2026-11-04, Active Support; geöffnet als #59617)

**TC-1, `Time#change` in der doppelten Stunde.** Wenn die Uhr im Herbst zurückgestellt wird, gibt es eine Stunde
zweimal; `change` baut die neue Zeit mit `Time.new(..., zone)`, und eine `TZInfo::Timezone` wirft dafür
`AmbiguousTime`, weil sie nicht weiß, welche der beiden gemeint ist (auch Active Models Präzisions-Cast ruft
`change(nsec:)` und wirft dann); bei Dublin wählt die Zone die falsche und die Zeit springt um eine Stunde. Jetzt
probiert `change` zuerst den alten UTC-Offset: Stimmt die Zone zu, ist es genau die gemeinte Zeit, sonst entscheidet
die Zone wie bisher; über alle Zeitumstellungen bis 2037 ändert sich das Ergebnis nur in diesen Fehlerfällen.

```ruby
t = Time.utc(2026, 10, 25, 0, 30).getlocal(TZInfo::Timezone.get("Europe/Berlin"))  # 02:30 +0200
t.change(sec: 1)   # vorher: TZInfo::AmbiguousTime, jetzt: 02:30:01 +0200
```

### Erklärung für Thomas: TH-1 (2026-11-04, Action View; geöffnet als #59606)

Aufzeichnung, Belege und PR-Text: [census-backlog](census-backlog.md#th-1-restore-the-template-handler-lookup-methods).

**TH-1, drei Template-Handler-Methoden zurück.** Als Rails die Liste der Template-Handler für Ractors auf
eingefrorene Daten umgestellt hat (#57874, noch nicht released), sind drei Methoden auf `ActionView::Template`
nebenbei weggefallen, darunter `registered_template_handler(:erb)`, mit der sich Markdown-Handler wie maildown den
ERB-Handler holen; auf main bricht deshalb jedes `.md`-Template beim ersten Kompilieren mit `NoMethodError` ab
(im Census die Mails von CodeTriage). Die drei Methoden kommen als Einzeiler zurück, die nur an die neue Liste
weiterreichen und für jede getestete Eingabe dasselbe liefern wie Rails 8.1; am Render-Pfad ändert sich nichts.

```ruby
ActionView::Template.registered_template_handler(:erb)   # 8.1: der ERB-Handler, main: NoMethodError
ActionView::Template::Handlers.template_handlers[:erb]   # neu: genau das macht die Methode jetzt
```

### Erklärungen für Thomas: T1 und T2 (2026-11-04, Action View; T1 als #59603 gemergt, T2 als Lead geparkt)

Aufzeichnung und PR-Texte: [actionview-render-c10](actionview-render-c10.md#pr-bodies-reviewed-drafts).

**T1, String-Attribute zuerst.** Jedes Attribut, das `tag.*`, `content_tag`, `link_to` oder ein Formular-Helper
schreibt, läuft durch `append_tag_option`, und dessen `case` prüfte jeden Wert erst gegen Array, Hash, Regexp und
Symbol, bevor ein String im `else` landete; in den Apps sind aber 90–98 % der Werte Strings. Ein `when String` ganz
vorne mit genau dem Code aus `else` spart drei Klassenprüfungen pro String-Attribut; ein String kann keine der
anderen Klassen sein, deshalb wird alles genau wie vorher escaped, nur Nicht-Strings zahlen eine Prüfung mehr.

```ruby
case "card"                       # vorher: Array? Hash? Regexp? Symbol? dann else
when String then escape("card")   # jetzt: sofort hier, gleicher Code wie else
```

**T2, Array-Attribute ohne SafeBuffer.** Bei `class: ["btn", "active"]` rief Rails `safe_join` auf, das den
zusammengefügten String in einen neuen SafeBuffer packt, und hängte ihn dann an einen normalen String an, wo das
„html_safe" keine Rolle spielt. Jetzt werden die Werte direkt escaped und mit Leerzeichen verbunden, wie es
`token_list` in derselben Datei schon tut; nur wer `safe_join` in seiner View überschreibt, sieht diese Werte nicht
mehr.

```ruby
view.safe_join(["btn", "<x>"], " ")                               # vorher: SafeBuffer, sofort weggeworfen
["btn", "<x>"].flatten.map! { ERB::Util.unwrapped_html_escape(_1) }.join(" ")  # jetzt: derselbe Text, ein String
```

### Erklärungen für Thomas: K1 und N1 (2026-11-04, Gems; geöffnet als rack/rack#2550 und sparklemotion/nokogiri#3759)

Aufzeichnung und PR-Texte: [gem-request-census-2](gem-request-census-2.md).

**K1, rack: Cookie-Wert ohne Hilfs-Array escapen.** Jedes `Set-Cookie`, das Rails schreibt (Session-Cookie und alle
anderen), läuft durch `Rack::Utils.set_cookie_header`. Die Methode packte einen einzelnen Wert erst in ein Array, ließ
`escape` per `map` darüber laufen und fügte das Ergebnis mit `join` wieder zusammen; dabei entstehen zwei Arrays und
ein String, die sofort weggeworfen werden. Jetzt wird ein einzelner Wert direkt escaped, Arrays laufen wie bisher;
der Header ist mit dem normalen `escape` für jeden Wert derselbe, nur ein `escape`-Override, das keinen String
zurückgibt, würde es merken.

```ruby
v = "a b;c"
[v].map { |x| Rack::Utils.escape(x) }.join("&")   # vorher: Array, Array, String, dann das Ergebnis
Rack::Utils.escape(v)                             # jetzt: nur das Ergebnis, "a+b%3Bc"
```

**N1, nokogiri: `children` einmal statt zweimal.** `DocumentFragment#css` fragte `children.any?` und suchte dann in
einem zweiten `children`; jeder Aufruf baut eine neue NodeSet und schickt sie durch die Decorators des Dokuments
(bei Loofah heißt das `extend` mit einem Modul, also eine eigene Singleton-Klasse). Jetzt wird die erste NodeSet
behalten und durchsucht; das Ergebnis ist dasselbe, weil zwischen den beiden Aufrufen nichts passiert. Action Text
ruft das beim Rendern von Rich Text auf.

```ruby
frag = Nokogiri::HTML5.fragment("<p><a href='/x'>x</a></p>")
frag.children.any? && frag.children.css("a")      # vorher: zwei NodeSets
(nodes = frag.children).any? && nodes.css("a")    # jetzt: eine
```

### Erklärungen für Thomas: CP-1 und CP-2 (2026-11-04; geöffnet als #59596 und #59597, beide gemergt)

PR-Texte: [rails-common-paths](rails-common-paths.md#pr-bodies-as-opened). Beide wurden am 2026-11-04 geöffnet
und am selben Morgen von amatsuda gemergt (rails/rails#59596, rails/rails#59597).

**CP-1, Statement Cache.** `Post.find(id)`, `find_by` und viele Assoziations-Reads laufen über den Statement Cache:
Rails baut das SQL einmal und merkt es sich. Bei jeder Ausführung gibt es diesen String an `to_sql_and_binds`
weiter, und das kopiert jeden noch nicht eingefrorenen String vorsorglich (`dup.freeze`), damit sich das SQL später
nicht ändern kann. Weil der gecachte String nie eingefroren war, wurde dasselbe SQL bei jeder Abfrage neu kopiert,
zwei Objekte pro Query; jetzt wird es einmal beim Cachen eingefroren. Sicher ist das, weil der String Rails selbst
gehört und nach dem Einfrieren nur noch gelesen wird; sichtbar wird es nur für Code, der denselben String in einem
eigenen `find_by_sql`-Override verändert (der veränderte auf main schon den Cache selbst, das wird jetzt zu einem
`FrozenError`).

```ruby
sql = +"SELECT * FROM posts WHERE id = ?"   # gecacht, nicht frozen
3.times { sql.dup.freeze }                   # vorher: bei jedem find eine Kopie
sql.freeze                                   # jetzt: einmal beim Cachen
3.times { sql.frozen? ? sql : sql.dup.freeze } # keine Kopie mehr
```

**CP-2, allow_browser.** Jede neue App hat `allow_browser versions: :modern` im `ApplicationController`, also prüft
jeder Request mit User-Agent die Browser-Version. Dafür wurde die feste Tabelle `:modern` bei jedem Request in einen
`HashWithIndifferentAccess` umgewandelt, obwohl das Ergebnis immer gleich ist. Jetzt passiert das einmal beim Laden
der Klasse, das Ergebnis ist eingefroren; Hashes, die die App selbst übergibt, werden weiter bei jedem Request
umgewandelt, damit Änderungen daran sichtbar bleiben. Ein Check wird so um etwa 3,5 µs (Interpreter) bzw. 1 µs
(YJIT) schneller; der Rest der Zeit ist das Parsen des User-Agents.

```ruby
SETS = { modern: { chrome: 120, firefox: 121 }.freeze }.freeze
SETS[:modern].with_indifferent_access["firefox"]   # vorher: pro Request neu gebaut
EXPANDED = SETS.transform_values { _1.with_indifferent_access.freeze }.freeze
EXPANDED[:modern]["firefox"]                        # jetzt: einmal gebaut, nur gelesen
```

### CP-3 und CP-5: PR-Texte und Erklärungen für Thomas (2026-11-04; CP-3 geöffnet als #59607 und gemergt, CP-5 verworfen)

CP-3 wurde am 2026-11-04 als rails/rails#59607 geöffnet und um 13:57 UTC von amatsuda gemergt. CP-5 wurde nach Sols zweiter Runde verworfen: der verankerte Regex braucht bei langen sicheren Segmenten etwa 47 Bytes Match-Stack pro Zeichen (10 Mio. Zeichen: 492 MB statt 24 MB Spitze), und keine verankerte Form vermeidet das. Messungen,
Reviews und Ablehnungen: [rails-common-paths-2](rails-common-paths-2.md).

**CP-3, Alias-Lookup.** Jede `where`-Bedingung fragt `type_for_attribute` nach dem Typ der Spalte, und das prüft
zuerst, ob der Name ein Alias ist (`alias_attribute`), mit `attribute_aliases.fetch(super, &:itself)`: im Normalfall
ohne Alias ruft Ruby dafür einen Block über `Symbol#to_proc` auf, was mehr kostet als der Lookup selbst. Jetzt steht
dort `attribute_aliases.fetch(name = super, name)`: der Name ist einfach der Default von `fetch`, ohne Block. Sicher
ist das, weil es weiter `fetch` ist (Hash-Defaults und gespeicherte `nil` wirken wie vorher) und die Alias-Tabelle
weiter vor `super` gelesen wird; Sols Review hatte gezeigt, dass die erste Fassung (`[] || name`) genau daran
abwich.

```ruby
aliases = { "headline" => "title" }.freeze
aliases.fetch("body", &:itself)   # vorher: "body", über einen Block-Aufruf
aliases.fetch("body", "body")     # jetzt: "body", Default statt Block
```

**CP-5, URL-Escaping.** Jeder URL-Helper (`post_path(@post)`) prüft jedes Segment, ob es escaped werden muss; meist
nicht (IDs, Slugs). Bisher suchte Rails nach einem unsicheren Zeichen (`/[^…]/`), und die Regex-Engine setzt diese
Suche an jeder Position neu an; jetzt prüft es in einem Durchlauf, ob der ganze String nur aus sicheren Zeichen
besteht (`/\A[…]*\z/`, dieselben Zeichenlisten). Das ist für jeden gültigen String dieselbe Aussage, auch die
Fehler bei kaputten Bytes sind gleich, und die Tests prüfen jetzt, dass sichere Segmente als dasselbe Objekt
zurückkommen und jedes Zeichen über beide Wege dasselbe ergibt, sodass eine zu enge oder zu weite Liste auffällt;
langsamer wird es erst bei Segmenten über etwa 600.000 Zeichen (dann greift ein knappes `Regexp.timeout` früher).

```ruby
UNSAFE = /[^a-z0-9-]/; SAFE = /\A[a-z0-9-]*\z/
"my-post".match?(UNSAFE)   # vorher: false, also nichts zu escapen (Suche ab jeder Position)
"my-post".match?(SAFE)     # jetzt: true, also nichts zu escapen (ein Durchlauf)
```

#### CP-3 body: Resolve attribute aliases with a fetch default instead of a block

> Active Record looks up a column's type with `type_for_attribute` several times for each condition in `where`, and on association reads, creates and updates; `Post.where(title:, published:).to_a` calls it eight times. Each lookup first resolves an alias with `attribute_aliases.fetch(super, &:itself)`. For the usual name without an alias, `fetch` then calls its block, and `&:itself` makes that a `Symbol#to_proc` call, which costs more than the lookup itself.
>
> This passes the resolved name as `fetch`'s default instead: `attribute_aliases.fetch(name = super, name)`. It is still `fetch`, so a Hash default or a stored `nil` is treated as before, and the receiver is still read before `super` converts the name, so even a `to_s` that defines an alias sees the same table. Rails already assigns inside a `fetch` argument this way in `calculations.rb`.
>
> | `Post.type_for_attribute("title")`, per call | Time, interpreter | Time, YJIT | Instructions, interpreter | Instructions, YJIT | Instructions, ZJIT |
> | --- | ---: | ---: | ---: | ---: | ---: |
> | main | 641 ns | 384 ns | 5,455 | 3,769 | 3,243 |
> | this PR | 561 ns (−12.5%) | 293 ns (−23.7%) | 4,788 (−12.2%) | 2,925 (−22.4%) | 2,305 (−28.9%) |
> | main, run again (change from the first run) | +1.3% | +0.3% | −0.00% | −0.13% | +0.04% |
>
> Objects per call are unchanged. Ruby 4.0.9, SQLite in memory, GC disabled; ZJIT on Ruby master 9aa0898240 ([script](https://github.com/thomasklemm/lowrail/blob/main/bench/upstream/common_paths_2/micro.rb)). Times are medians of 15 runs in rotating order on one CPU; instructions are Callgrind's count for 3,000 calls minus its count for none, divided by 3,000, median of three runs. The two-condition `where` above runs 0.47% fewer instructions interpreted and about 1.4% fewer with YJIT. On ruby-bench (Rails 8.1 with the method patched in), shipit (about 21,600 lookups per iteration) runs 0.11% fewer instructions per iteration with the interpreter; railsbench, which makes no lookups, moves by up to 0.08% between two builds, so smaller changes there are noise. In a CPU census of 20 open-source Rails apps on Rails main, this lookup ran in all 20 and took 0.18% of interpreted instructions (0.39% with YJIT); I found it there with Lowrail, my research project ([notes](https://github.com/thomasklemm/lowrail/blob/main/docs/upstream/rails-common-paths-2.md)).

#### CP-5 body: Check URL components for unsafe characters with an anchored match

> Every URL helper escapes each dynamic segment through `UriEncoder#escape`, and since #59058 it returns a segment as is when nothing in it needs escaping, which is nearly always (ids, slugs). It finds that out by searching for an unsafe character with a negated class such as `/[^...]/`, which the regexp engine tries again from every position.
>
> This matches the whole component against the safe characters instead, with `/\A[...]*\z/` built from the same character lists, as `xml_name_escape` does with `SAFE_XML_TAG_NAME_REGEXP`. For every valid string in an ASCII-compatible encoding, one pattern matches exactly when the other doesn't; invalid bytes and incompatible encodings raise the same errors in both, and components that need escaping go through the same `gsub` as before. Measured in wall time, only components longer than about 600,000 characters take longer than before (2–3×), so with a global `Regexp.timeout` such components time out sooner; URL components that long don't occur in practice. The new tests check that safe components come back as the same object and that every ASCII character gives the same result through the early return as through escaping, so a safe pattern narrower or wider than its escaping pattern fails them. As before, a component that overrides `match?` itself can change the result, now in the opposite direction.
>
> | `page_path("my-first-post-about-rails")` (`get "/pages/:slug"`), per call | Time, interpreter | Time, YJIT | Instructions, interpreter | Instructions, YJIT | Instructions, ZJIT |
> | --- | ---: | ---: | ---: | ---: | ---: |
> | main | 4,870 ns | 2,767 ns | 37,570 | 20,624 | 26,896 |
> | this PR | 4,777 ns (−1.9%) | 2,449 ns (−11.5%) | 34,465 (−8.3%) | 17,435 (−15.5%) | 23,936 (−11.0%) |
> | main, run again (change from the first run) | +0.7% | +0.3% | +0.10% | −0.02% | −0.00% |
>
> Objects per call are unchanged. Ruby 4.0.9, GC disabled; ZJIT on Ruby master 9aa0898240 ([script](https://github.com/thomasklemm/lowrail/blob/main/bench/upstream/common_paths_2/micro_url.rb)). Times are medians of 15 runs in rotating order on one CPU; instructions are Callgrind's count for 3,000 calls minus its count for none, divided by 3,000. `escape_segment` itself runs 42% fewer instructions for that slug and 11% fewer for `"123"` (interpreter), and `post_path(post)` with an id 1.1% fewer interpreted and 2.5% fewer with YJIT, against A/As of 0.13% and 0.26%. On ruby-bench (Rails 8.1 with the method patched in), only shipit moves clearly beyond the noise between two builds (up to 0.1% here): 0.13% fewer instructions per iteration with the interpreter and 0.31% fewer with YJIT. railsbench's 9,670 escapes per iteration are numeric ids, which save about 350 instructions each, about 0.05% of an iteration. In a CPU census of 20 open-source Rails apps on Rails main, this check ran in 12 and took 0.10% of interpreted instructions; I found it there with Lowrail, my research project ([notes](https://github.com/thomasklemm/lowrail/blob/main/docs/upstream/rails-common-paths-2.md)).

### R1: Erklärung für Thomas (2026-11-04, Ruby 4.1; geöffnet als #59611)

Aufzeichnung, Prüfung und PR-Text: [ruby-4.1-readiness](ruby-4.1-readiness.md#r1-declare-prism-as-a-dependency).

**R1, prism als Abhängigkeit.** In Ruby 4.1 ist prism kein Default-Gem mehr, sondern ein Bundled Gem: unter Bundler
lässt es sich nur noch laden, wenn es im Bundle steht. Rails main lädt prism in Action View (Template-Digests,
Eager Loading) und in Railties (Test-Runner, `bin/rails notes`), deklariert es aber nicht; Apps bekommen es heute nur
zufällig über minitest 6, irb oder rdoc, und ohne die gibt es auf 4.1 einen `LoadError`. Die Änderung trägt
`prism` ohne Version in beide Gemspecs ein, genau wie Rails es für `cgi` und `tsort` gemacht hat; alle prism-APIs,
die Rails aufruft, gibt es schon in der Version, die Ruby 3.3 mitbringt.

```ruby
# Gemfile ohne minitest 6 / irb ≥ 1.17 / rdoc, Ruby 4.1:
ActionView.eager_load!   # vorher: LoadError: cannot load such file -- prism
                         # jetzt: prism kommt über actionview.gemspec ins Bundle
```

