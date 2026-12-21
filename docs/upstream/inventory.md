# Upstream inventory · 2026-12-20

**No open PR waits on us.** Thomas [answered](https://github.com/freerange/mocha/pull/809#issuecomment-7895050184) the AI-policy question on freerange/mocha#809 (MO1) on 2026-12-20; `floehopper` [acknowledged](https://github.com/freerange/mocha/pull/809#issuecomment-7908320736) it on 2026-12-21 and will fix the Ruby 4.1 ENV failure himself. No merge conflicts remain across open PRs (`RUBY19681` was rebased and CI is green). No unanswered post-merge questions. Six heads have failed jobs (including `sqlite3-ruby#770`'s known Windows Ractor timeout from `DRV7`), none confirmed to be caused by our changes. The other 50 PRs and nine issues await maintainers.

Since October 19: baseline snapshot **2026-12-19** counted **263 PRs** (159 merged, 57 closed unmerged, 47 open, no drafts) and **22 issues** (13 closed, nine open); **2026-12-20 live refresh** adds [ruby/ruby#20945](https://github.com/ruby/ruby/pull/20945) (`RUC1`) and [rails/rails#60776](https://github.com/rails/rails/pull/60776) (`PGC1`), [#60777](https://github.com/rails/rails/pull/60777) (`DT1`), [#60778](https://github.com/rails/rails/pull/60778) (`ME1`) (51 open PRs). [Ledger](contributions.md#counts-2026-12-19) · [GitHub snapshot at 10:22 UTC and job logs](../../bench/upstream/inventory/2026-12-18/README.md). Replace this snapshot on refresh.

## Waiting on us · nothing

[freerange/mocha#809](https://github.com/freerange/mocha/pull/809) (`MO1`) stays open for `floehopper` to decide. Thomas told him the PR was made with AI help and so does not fit Mocha's new AI policy (`#814`), and asked whether he should close it; `floehopper` replied "OK. Thanks for explaining." and will fix the ENV failure himself before Ruby 4.1. We don't close it or comment further unless he asks. The earlier `RUBY19681` conflict is resolved (rebased onto master, 137/137 CI passed), `RUC1` is open as [ruby/ruby#20945](https://github.com/ruby/ruby/pull/20945) (138/138 CI passed), `PGC1`/`DT1`/`ME1` are open as `rails/rails#60776`/`#60777`/`#60778`, and the `flavorjones` rebases are pushed. `ACP1`, `IES1`, `MEC1`, `DRV7` and `PUMA1` remain held/parked.

| PR | Queue | Last action (UTC) | Our next step |
| --- | --- | --- | --- |
| [freerange/mocha#809](https://github.com/freerange/mocha/pull/809) | MO1 | floehopper 12-21 | **None:** Thomas [disclosed the AI help](https://github.com/freerange/mocha/pull/809#issuecomment-7895050184) and offered to close; `floehopper` [acknowledged](https://github.com/freerange/mocha/pull/809#issuecomment-7908320736) and will fix the Ruby 4.1 ENV failure himself. The PR stays open for him to decide. |

## After merge or closure · no replies owed

These are all nine conversations with later comments among the 73 finished items updated since November 20. Dates below are the last comments on the original threads.

| Item | Queue | Last comment | Next |
| --- | --- | --- | --- |
| [rails/rails#59611](https://github.com/rails/rails/pull/59611#issuecomment-7484607924) | none | Thomas 12-14 | [Answered kares](https://github.com/rails/rails/pull/59611#issuecomment-7699969002) on Prism at runtime and JRuby. No further question. |
| [ruby/strscan#223](https://github.com/ruby/strscan/issues/223#issuecomment-7661345043) | none | kou 12-12 | No reply owed. kou asked the reporter for a new issue. mojavelinux filed [#237](https://github.com/ruby/strscan/issues/237); [#238](https://github.com/ruby/strscan/pull/238) merged 12-13 with a UTF-8 workaround. On Ruby 4.0.7, [Journey with strscan master](../../bench/upstream/inventory/2026-12-18/strscan.txt) raised on both original Shift_JIS and UTF-16LE examples without hanging. |
| [hashie/hashie#662](https://github.com/hashie/hashie/pull/662#issuecomment-7243191677) | HM5 | dblock 11-28 | Done: [#663](https://github.com/hashie/hashie/pull/663) and [#664](https://github.com/hashie/hashie/pull/664) landed the Duel and Danger requests. |
| [hashie/hashie#659](https://github.com/hashie/hashie/pull/659#issuecomment-7227673119) | HD1 | Thomas 11-27 | Done: answered dblock's suggestions, including the suffix change in #661. |
| [rails/rails#59671](https://github.com/rails/rails/pull/59671#issuecomment-7229844365) | E2 | scarroll32 11-27 | Done: Ransack 6.1.3 release confirmed. |
| [hashie/hashie#656](https://github.com/hashie/hashie/pull/656#issuecomment-7192481739) | HM1 | dblock 11-26 | Thanks only. No action. |
| [hashie/hashie#674](https://github.com/hashie/hashie/pull/674#issuecomment-7279484303) | HM6 | dblock 11-30 | Shift_JIS observation. No ask. |
| [rails/rails#59984](https://github.com/rails/rails/pull/59984#issuecomment-7215874479) | UG82K | Thomas 11-27 | Acknowledged the PR cap. No reply due. |
| [rails/rails#60073](https://github.com/rails/rails/pull/60073#issuecomment-7306563244) | PM3 | Thomas 12-01 | Accepted closure. Leave closed. |

## Six PRs have failed jobs

| PR | Evidence on head and base | Who acts |
| --- | --- | --- |
| Rack #2557 | The same two **Sinatra** `CommonMarkerTest` failures on Ruby 3.3, 3.4 and 4.0 on [head](https://github.com/rack/rack/actions/runs/46493626070) and [main on 12-14](https://github.com/rack/rack/actions/runs/49089707792). [Latest main](https://github.com/rack/rack/actions/runs/50085959106) passes Rack’s own suites but fails a downstream spec, `expect(uploaded_paths.size).to eq(3)`. | Rack decides whether to merge despite downstream failures. |
| Ruby #20169 | Windows `TestIO#test_copy_stream_socket6` timed out on [head](https://github.com/ruby/ruby/actions/runs/46014301659/job/140559383679) and independently on [master 12-07](https://github.com/ruby/ruby/actions/runs/47901194481/job/146916308534). The latest master Windows run passed. | Ruby reviews the ZJIT change. |
| Ruby #19492 | Omnibus compilation job 21 timed out on [head](https://github.com/ruby/ruby/actions/runs/49918770818/job/153852143990) and [recorded base](https://github.com/ruby/ruby/actions/runs/49914985002/job/153838641820). Latest master passed. | Ruby reviews the counter change. |
| Ruby #19487 | [Same timeout](https://github.com/ruby/ruby/actions/runs/49288850142/job/151651119341), but its own [base](https://github.com/ruby/ruby/actions/runs/49288818944/job/151651039399) and latest master passed. The independent failure above shows this can happen without our change. | Ruby can rerun job 21. Cause on this head unconfirmed. |
| sqlite3-ruby #770 | `x64-mingw-ucrt 4.0` timed out in `test_exit_while_a_ractor_callback_blocks` (134/135 passed); the same test timed out on main's scheduled run on the base commit ([DRV7](../../bench/upstream/drv7/README.md)). | flavorjones reviews row sizing. |
| Cells #75 | [16 failures](https://github.com/trailblazer/cells-rails/actions/runs/42038773640): Logger, `ostruct`, Rails test argument counts and SimpleForm. No checks on master tip for comparison. | Maintainers decide on the matrix. No matched base control. |

## Ruby 4.1: which of our ruby/ruby PRs ship in 4.1.0

**All 18 of our PRs merged into master ship in 4.1.0; none was reverted.** 4.1.0 is tagged from master (no
`ruby_4_1` branch exists yet), so 15 are already in 4.1.0-preview2 (`30054fe83a`) and three merged afterwards. Our
nine open PRs reach 4.1.0 only if they merge before the tag. After that, ZJIT and YJIT changes go to 4.2, and the
three bug fixes reach 4.1.x only through a backport. Checked on 2026-12-21 with `git merge-base --is-ancestor`
against `v4.1.0-preview2` and master `ad610c487e`. On release day, rerun it against `v4.1.0`.

| PRs | State | 4.1.0 |
| --- | --- | --- |
| [#19484](https://github.com/ruby/ruby/pull/19484), [#19485](https://github.com/ruby/ruby/pull/19485), [#19538](https://github.com/ruby/ruby/pull/19538), [#19554](https://github.com/ruby/ruby/pull/19554), [#19586](https://github.com/ruby/ruby/pull/19586), [#19648](https://github.com/ruby/ruby/pull/19648), [#19660](https://github.com/ruby/ruby/pull/19660), [#19678](https://github.com/ruby/ruby/pull/19678), [#19680](https://github.com/ruby/ruby/pull/19680) (`ZWB1`), [#19682](https://github.com/ruby/ruby/pull/19682), [#19699](https://github.com/ruby/ruby/pull/19699), [#19909](https://github.com/ruby/ruby/pull/19909) (`ZNE1`), [#19976](https://github.com/ruby/ruby/pull/19976) (`ZRS1`), [#19982](https://github.com/ruby/ruby/pull/19982) (`OTS1`), [#20172](https://github.com/ruby/ruby/pull/20172) (`TN2`) | merged 10-29 to 11-26 | **in 4.1.0** (already in preview2) |
| [#20782](https://github.com/ruby/ruby/pull/20782) (`LEC1`), [#20266](https://github.com/ruby/ruby/pull/20266) (`SHK1`), [#20302](https://github.com/ruby/ruby/pull/20302) (`PEV1`) | merged 12-17 and 12-18 | **in 4.1.0** (on master, after preview2) |
| [#19619](https://github.com/ruby/ruby/pull/19619) (`[4.0]` backport of #19554) | merged to `ruby_4_0` | in 4.0.10; 4.1.0 has #19554 |
| [#19620](https://github.com/ruby/ruby/pull/19620) (`[3.4]` backport of #19554) | merged to `ruby_3_4` | on `ruby_3_4`, not in 3.4.9; next 3.4 release |
| [#20261](https://github.com/ruby/ruby/pull/20261) (`BT1`), [#20267](https://github.com/ruby/ruby/pull/20267) (`URF1`), [#20945](https://github.com/ruby/ruby/pull/20945) (`RUC1`) | open bug fixes | only if merged before the tag; otherwise 4.2, or 4.1.x by backport |
| [#19487](https://github.com/ruby/ruby/pull/19487), [#19492](https://github.com/ruby/ruby/pull/19492) (YJIT); [#19659](https://github.com/ruby/ruby/pull/19659), [#19681](https://github.com/ruby/ruby/pull/19681), [#19912](https://github.com/ruby/ruby/pull/19912) (`ZS1`), [#20169](https://github.com/ruby/ruby/pull/20169) (`ZSV1`) (ZJIT) | open | only if merged before the tag; otherwise 4.2 |

## Waiting on maintainers · 50 PRs and 9 issues

Last action counts opening, commits, pushes, review activity, labels and comments on the item. It excludes bot accounts, subscriptions and references from elsewhere. Days count UTC calendar days since the last maintainer action, or **from opening** when there was none. No pings.

### Maintainers have responded

| Item | Queue | Last action | Maintainer · days | Maintainer's next step |
| --- | --- | --- | --- | --- |
| [ruby/ruby#19912](https://github.com/ruby/ruby/pull/19912) | ZS1 | Thomas 12-18 | XrXr · 11 | Re-review after the [requested split](https://github.com/ruby/ruby/pull/19912#issuecomment-7779098391). Thomas reverted the fix in `a147908861`, then merged master with [LEC1](https://github.com/ruby/ruby/pull/20782) in `ef2ddb60ed`. All 137 checks passed. The change request predates the split. |
| [ruby/ruby#19681](https://github.com/ruby/ruby/pull/19681) | RUBY19681 | Thomas 12-19 | k0kubun · 24 | Re-review after the 12-19 rebase onto master (test-only conflict in `lir.rs`, head `6623f0d708`). All 137 checks passed. Thomas writes any reply himself per [tekknolagi’s warning](https://github.com/ruby/ruby/pull/19681#issuecomment-7388967339). |
| [ruby/ruby#19659](https://github.com/ruby/ruby/pull/19659) | RUBY19659 | Thomas 12-14 | XrXr · 25 | Re-review the block argument planner. The [change request](https://github.com/ruby/ruby/pull/19659#pullrequestreview-6046725784) predates our rewrite and reply. 137 passed, one skipped. |
| [ruby/ruby#19487](https://github.com/ruby/ruby/pull/19487) | RUBY19487 | Thomas 12-14 | k0kubun · 58 | Recheck YJIT `super` after the rebase. Approval predates the rebound-block fallback. |
| [rack/rack#2557](https://github.com/rack/rack/pull/2557) | RK3 | Thomas 11-30 | jeremyevans · 19 | Recheck `e348e55` after the 11-29 approval and 11-30 private constant request. |
| [ruby/ruby#20261](https://github.com/ruby/ruby/pull/20261) | BT1 | Thomas 11-30 | nobu · 19 | Review backtraces after our answer. NUL rejection moved to #20302. |
| [Shopify/ruby#1131](https://github.com/Shopify/ruby/issues/1131) | none | XrXr 11-17 | XrXr · 32 | Track rebound `super` alongside Bug #22562. No ask. |
| [sparklemotion/sqlite3-ruby#769](https://github.com/sparklemotion/sqlite3-ruby/pull/769) | DRV1 | Thomas 12-19 | flavorjones · 36 | Review UTF-8 binding after the new push (`07a367dddc`, [note](https://github.com/sparklemotion/sqlite3-ruby/pull/769#issuecomment-7865848927)). All 135 checks passed. The account's review acknowledgment was automated. |
| [sparklemotion/sqlite3-ruby#770](https://github.com/sparklemotion/sqlite3-ruby/pull/770) | DRV2 | Thomas 12-19 | flavorjones · 37 | Review row sizing after the new push (`633f2ca175`). Both promised rebases followed #773. 134/135 passed; only known `x64-mingw-ucrt 4.0` Ractor timeout (`DRV7`). |
| [sparklemotion/nokogiri#3759](https://github.com/sparklemotion/nokogiri/pull/3759) | NOKO3759 | Thomas 12-19 | flavorjones · 44 | Review the fragment `children` change after [our rebase note](https://github.com/sparklemotion/nokogiri/pull/3759#issuecomment-7865454229). AppVeyor passed. |
| [trailblazer/cells-rails#75](https://github.com/trailblazer/cells-rails/pull/75) | CELLS75 | Thomas 11-05 | apotonick · 44 | Review NavigationHelper. We answered the Lowrail question and offered CI help if wanted. |
| [rack/rack#2550](https://github.com/rack/rack/pull/2550) | RACK2550 | Thomas 11-25 | jeremyevans · 45 | Recheck the later push. Approval was 11-04. |
| [ruby/ruby#19492](https://github.com/ruby/ruby/pull/19492) | RUBY19492 | Thomas 12-16 | k0kubun · 58 | Recheck the 12-16 push after 10-22 approval. Thomas updated the Sequel counts in the description 12-19. |

### No direct maintainer response

Thomas made the last action in each row. CI covers reported head checks only. A dash means no checks returned. Skips and cancellations are not passes. The next step belongs to the repository's maintainers unless noted.

| Item | Queue | Last (Thomas) | Days open | CI | Next |
| --- | --- | --- | ---: | --- | --- |
| [Shopify/tapioca#2748](https://github.com/Shopify/tapioca/pull/2748) | TAP2748 | 11-18 | 60 | passed | Review Configurable reflection and add the bugfix label. |
| [rails/importmap-rails#336](https://github.com/rails/importmap-rails/pull/336) | IMP336 | 11-18 | 58 | passed | Review: Cache the modulepreload tags of an entry point and build them with fewer objects |
| [rubocop/rubocop-performance#550](https://github.com/rubocop/rubocop-performance/pull/550) | RCP550 | 11-18 | 58 | – | Review: Mark Performance/ChainArrayAllocation as unsafe and document ownership |
| [rubocop/rubocop-performance#551](https://github.com/rubocop/rubocop-performance/pull/551) | RCP551 | 11-18 | 58 | – | Review: [Fix #471] Preserve RedundantStringChars autocorrection boundaries |
| [tzinfo/tzinfo#171](https://github.com/tzinfo/tzinfo/pull/171) | TZ2 | 11-05 | 58 | – | Review: Decode signed 64-bit zoneinfo transition times directly |
| [rubocop/rubocop-performance#552](https://github.com/rubocop/rubocop-performance/pull/552) | RCP552 | 10-22 | 58 | – | Review: Clarify Performance/Casecmp Unicode and ASCII safety |
| [Shopify/ruby#1095](https://github.com/Shopify/ruby/issues/1095) | none | 11-03 | 46 | n/a | Triage: ZJIT: Rest parameter copies a caller-built splat array that the interpreter reuses |
| [rails/rails#59565](https://github.com/rails/rails/pull/59565) | PR59565 | 12-19 | 46 | 4/4 passed | Review: Hint at casts when PostgreSQL rejects a bind parameter after a type name or IS (rebased head `81c6e52844`) |
| [ruby-i18n/i18n#763](https://github.com/ruby-i18n/i18n/pull/763) | I18N763 | 11-18 | 46 | – | Review: Skip the String comparison when a fallback hits the requested locale |
| [ruby-i18n/i18n#764](https://github.com/ruby-i18n/i18n/pull/764) | I18N764 | 11-18 | 46 | – | Review: Avoid wrapping scalar defaults in an Array in Fallbacks#extract_non_symbol_default! |
| [ruby-i18n/i18n#765](https://github.com/ruby-i18n/i18n/pull/765) | I18N765 | 11-18 | 46 | – | Review: Build the fallback options without a keyword Hash |
| [getlago/lago-expression#91](https://github.com/getlago/lago-expression/pull/91) | LAGO91 | 11-03 | 46 | – | Review: Allow building on Ruby 4.1 |
| [Shopify/ruby#1101](https://github.com/Shopify/ruby/issues/1101) | none | 11-03 | 46 | n/a | Triage: YJIT/ZJIT: Hash.new skips a call-site refinement of Hash#initialize |
| [ruby-i18n/i18n#766](https://github.com/ruby-i18n/i18n/pull/766) | I18N766 | 11-18 | 46 | – | Review: Check for Fiber storage once in I18n.config |
| [rails/propshaft#289](https://github.com/rails/propshaft/pull/289) | PSH289 | 11-03 | 46 | passed | Review: Compute logical paths without Pathname#relative_path_from |
| [rails/rails#59622](https://github.com/rails/rails/issues/59622) | none | 11-04 | 45 | n/a | Triage overridden primary keys (`seanpdoyle` labeled `activerecord` + `With reproduction steps` 12-19). |
| [shioyama/mobility#692](https://github.com/shioyama/mobility/issues/692) | none | 11-05 | 44 | n/a | Review [#693](https://github.com/shioyama/mobility/pull/693) for translated queries. |
| [chaadow/active_record-acts_as#61](https://github.com/chaadow/active_record-acts_as/issues/61) | none | 11-05 | 44 | n/a | Triage: Rails main: gem fails to load, and `where` skips the `where!` override |
| [discourse/discourse#45658](https://github.com/discourse/discourse/pull/45658) | DS1 | 12-14 | 44 | 2 passed, 5 workflows need approval | Approve [CI](https://github.com/discourse/discourse/actions/runs/49293762239) after the rebase, then review: Scope Category#category_channels to the category's channels |
| [ClosureTree/with_advisory_lock#149](https://github.com/ClosureTree/with_advisory_lock/issues/149) | none | 11-05 | 44 | n/a | Decide with #150 on transaction-level locks. |
| [ClosureTree/with_advisory_lock#150](https://github.com/ClosureTree/with_advisory_lock/pull/150) | WAL150 | 11-26 | 44 | – | Review: Hold transaction-level try locks until the transaction ends on Rails 8.2+ |
| [ruby/ruby-bench#569](https://github.com/ruby/ruby-bench/pull/569) | RB569 | 11-18 | 44 | passed | Review: Record the marking time of each minor and major GC in harness-gc |
| [ruby/ruby-bench#570](https://github.com/ruby/ruby-bench/pull/570) | RB570 | 11-18 | 44 | passed | Review: Print GC harness averages without truncating them |
| [ruby/ruby-bench#571](https://github.com/ruby/ruby-bench/pull/571) | RB571 | 11-14 | 44 | passed | Review: Run lobsters with a fixed clock |
| [tzinfo/tzinfo#175](https://github.com/tzinfo/tzinfo/pull/175) | TZ1 | 11-05 | 44 | – | Review: Return early from TimezoneTransition#== for the same object |
| [ruby/ruby-bench#574](https://github.com/ruby/ruby-bench/pull/574) | RB-PV | 11-18 | 43 | passed | Review: Test significance across processes with --runs |
| [ruby/ruby-bench#575](https://github.com/ruby/ruby-bench/pull/575) | RBW1 | 11-18 | 43 | passed | Review: Add a blog benchmark that writes |
| [rmosolgo/graphql-ruby#5908](https://github.com/rmosolgo/graphql-ruby/pull/5908) | GQ1 | 11-18 | 31 | passed | Review: Cache Warden type and field lookups by name |
| [ruby/ruby#20169](https://github.com/ruby/ruby/pull/20169) | ZSV1 | 11-27 | 24 | Windows timeout | Review ZJIT ivar profiling. |
| [Shopify/ruby#1133](https://github.com/Shopify/ruby/issues/1133) | none | 11-25 | 24 | n/a | Decide whether to close: [k0kubun's commit](https://github.com/k0kubun/ruby/commit/419ef6f92bcc0a6b573da5aec24d4f793c65f20d) keeps the keyword Hash for forwarding on headline13–17. Headline18 passes the original args. Source checked only. |
| [coorasse/cancancan#941](https://github.com/coorasse/cancancan/pull/941) | CC1 | 11-27 | 24 | – | Review: Allocate less when a rule is defined |
| [ruby/uri#276](https://github.com/ruby/uri/pull/276) | UR1 | 11-28 | 22 | – | Review: Decode URI components with cgi/escape |
| [ruby/ruby#20267](https://github.com/ruby/ruby/pull/20267) | URF1 | 11-27 | 22 | 138 passed, 1 skipped | Review: Continue the method search after an unused module refinement in resolve_refined_method |
| [Shopify/rubydex#1111](https://github.com/Shopify/rubydex/pull/1111) | RDX1 | 11-30 | 19 | 2 passed, 1 skipped | Review: Exclude anonymous namespaces from dead code candidates |
| [Shopify/rubydex#1112](https://github.com/Shopify/rubydex/pull/1112) | RDX2 | 11-30 | 19 | 2 passed, 1 skipped | Review: Index arguments of the call shorthand foo.(arg) |
| [Shopify/rubydex#1113](https://github.com/Shopify/rubydex/pull/1113) | RDX3 | 11-30 | 19 | 2 passed, 1 skipped | Wait for #1116, then we rebase the mixin references. |
| [Shopify/rubydex#1115](https://github.com/Shopify/rubydex/pull/1115) | RDX5 | 11-30 | 19 | 2 passed, 1 skipped | Review: Index explicitly passed files without a Ruby extension |
| [Shopify/rubydex#1116](https://github.com/Shopify/rubydex/pull/1116) | RDX8 | 11-30 | 19 | 2 passed, 1 skipped | Review mixin name locations first. |
| [Shopify/rubydex#1117](https://github.com/Shopify/rubydex/issues/1117) | none | 11-30 | 19 | n/a | Triage: Constant read stays unresolved inside a deeper compact namespace |
| [Shopify/rubydex#1118](https://github.com/Shopify/rubydex/pull/1118) | RDX7 | 11-30 | 19 | 2 passed, 1 skipped | Wait for #1116, then we rebase dynamic mixin arguments. |
| [Shopify/rubydex#1119](https://github.com/Shopify/rubydex/pull/1119) | RDX9 | 11-30 | 19 | 2 passed, 1 skipped | Review: Detach every reference sharing a name when unresolving dependents |
| [basecamp/thruster#167](https://github.com/basecamp/thruster/pull/167) | THR167 | 12-01 | 19 | – | Human review of release flags. Only Copilot approved, before the push. |
| [ruby/ruby#20945](https://github.com/ruby/ruby/pull/20945) | RUC1 | 12-19 | 1 | 138/138 passed | Review: Keep defined_class when an active refinement undefines a module method |
| [rails/rails#60776](https://github.com/rails/rails/pull/60776) | PGC1 | 12-20 | 0 | pending | Review: Cache PostgreSQL column type lookups per result |
| [rails/rails#60777](https://github.com/rails/rails/pull/60777) | DT1 | 12-20 | 0 | pending | Review: Skip attributes that are only in the row when tracking changes |
| [rails/rails#60778](https://github.com/rails/rails/pull/60778) | ME1 | 12-20 | 0 | pending | Review: Reuse keyed OpenSSL ciphers and encoded IV length in MessageEncryptor |
