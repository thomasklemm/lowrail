# Upstream inventory · 2026-12-14

**Three Ruby PRs conflict, Mocha needs a branch decision and one merged Rails PR has an unanswered question.** The other 46 open PRs and 11 open issues await maintainers. No current failed job established a regression from our changes.

Since October 19: **262 PRs** (155 merged, 57 closed unmerged, 50 open, no drafts) and **22 issues** (11 closed, 11 open). [Ledger](contributions.md#counts-2026-12-14) · [GitHub data and job logs](../../bench/upstream/inventory/2026-12-14/README.md). Replace this snapshot on refresh.

## Waiting on us · 4 open PRs

The three Ruby PRs conflict with master. The Ruby work is already assigned. Recheck the new heads before pushing and get Thomas's approval.

| PR | Queue | Last action (UTC) | Our next step |
| --- | --- | --- | --- |
| [ruby/ruby#19912](https://github.com/ruby/ruby/pull/19912) | ZS1 | XrXr 12-08 | [Separate PR requested for `71092414c1`](https://github.com/ruby/ruby/pull/19912#pullrequestreview-6247918557) after our review fixes. The split is prepared as [LEC1](../../bench/upstream/pr-queue/items/LEC1.md). Opening it needs Thomas: it would be our 11th open ruby/ruby PR, over the cap of 10. Thomas also decides the order: ZS1 merges after LEC1, or keeps the fix until LEC1 lands. Without the fix, ZS1's cache clear brings back the [alias bug](../../bench/upstream/pr-queue/items/ZS1.md). Then rebase ZS1 and recheck CI. |
| [ruby/ruby#19659](https://github.com/ruby/ruby/pull/19659) | RUBY19659 | Thomas 11-26 | Resolve the conflict and retest the block argument planner. XrXr's [11-24 request](https://github.com/ruby/ruby/pull/19659#pullrequestreview-6046725784) predates our planner rewrite and reply. The review still says changes requested. |
| [ruby/ruby#19487](https://github.com/ruby/ruby/pull/19487) | RUBY19487 | Thomas 11-10 | Rebase YJIT `super` and retest rebound blocks. k0kubun approved 10-22, before the fallback change. |
| [freerange/mocha#809](https://github.com/freerange/mocha/pull/809) | MO1 | Thomas 12-14 | Thomas to decide whether to merge main into `c3416a63` for JRuby. Review remains with floehopper (13 days): our [12-03 reply](https://github.com/freerange/mocha/pull/809#issuecomment-7380528922) addressed all three unresolved threads. |

## After merge or closure · one reply owed

These are all nine conversations with later comments among the 67 finished items updated since November 20. Dates below are the last comments on the original threads.

| Item | Queue | Last comment | Next |
| --- | --- | --- | --- |
| [rails/rails#59611](https://github.com/rails/rails/pull/59611#issuecomment-7484607924) | none | kares 12-07 | **Us:** Thomas to review the [draft reply](../../bench/upstream/readiness/prism-runtime-2026-12-14/kares-reply-draft.md) on Prism at runtime and JRuby before posting. [#60084](https://github.com/rails/rails/pull/60084) addressed the version constraint, not dependency placement. |
| [ruby/strscan#223](https://github.com/ruby/strscan/issues/223#issuecomment-7661345043) | none | kou 12-12 | No reply owed. kou asked the reporter for a new issue. mojavelinux filed [#237](https://github.com/ruby/strscan/issues/237); [#238](https://github.com/ruby/strscan/pull/238) merged 12-13 with a UTF-8 workaround. **Us:** check whether Journey's route-path loop still hangs on Shift_JIS paths after the closing commit `f6a97fab`; #238 covers only UTF-8. |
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
| Rack #2557 | The same two **Sinatra** `CommonMarkerTest` failures on Ruby 3.3, 3.4 and 4.0 on [head](https://github.com/rack/rack/actions/runs/46493626070) and [main](https://github.com/rack/rack/actions/runs/49089707792). | Rack decides whether to merge despite downstream failures. |
| Ruby #20169 | Windows `TestIO#test_copy_stream_socket6` timed out on [head](https://github.com/ruby/ruby/actions/runs/46014301659/job/140559383679) and independently on [master 12-07](https://github.com/ruby/ruby/actions/runs/47901194481/job/146916308534). The latest master Windows run was pending. | Ruby reviews the ZJIT change. |
| Mocha #809 | [JRuby 21735](https://app.circleci.com/workflow/e3213e72-96be-4cd2-bed2-a110033b7d99/job/f38ffceb-a751-454a-8060-dc38aaab9847) and recorded base 21531 hit the same two `MockTest` syscall errors. Current main 21718 passed. Earlier head job 21395 stopped at package installation, masking our separate test error. | Thomas decides on merging main. [Local runs](../../bench/upstream/ruby-differential/evidence/mocha-env/jruby-2026-12-14) show the new head fixes our `Ractor` error and the combined tree passes. |
| Ruby #19492 | Both Windows ARM jobs hit MSVC C1001 in `thread_sync.c:446` on [head](https://github.com/ruby/ruby/actions/runs/43713337073) and a [master push the same day](https://github.com/ruby/ruby/actions/runs/43716589857). Both workflows succeeded overall. The recorded PR base passed both jobs. | Ruby decides on merge. |
| Ruby #19912 | [Miscellaneous checks](https://github.com/ruby/ruby/actions/runs/48036398525/job/147374148479) rewrote the `man/ruby.1` date. The PR doesn't touch `man/`. The date step runs only on pull requests, so the base and master runs skipped it and give no control. Master's [11fb450fac](https://github.com/ruby/ruby/commit/11fb450facb8308263cb523aa2abc79773bd0b2a) edited `man/ruby.1` ten commits after the PR's recorded base and before this run, so the step likely compared against master's edit through the merge ref. | Us: recheck after the assigned rebase. Likely not from our change. |
| Cells #75 | [16 failures](https://github.com/trailblazer/cells-rails/actions/runs/42038773640): Logger, `ostruct`, Rails test argument counts and SimpleForm. No checks on master tip for comparison. | Maintainers decide on the matrix. No matched base control. |

## Waiting on maintainers · 46 PRs and 11 issues

Last action counts opening, commits, pushes, review activity, labels and comments on the item. It excludes bot accounts, subscriptions and references from elsewhere. Days count UTC calendar days since the last maintainer action, or **from opening** when there was none. No pings.

### Maintainers have responded

| Item | Queue | Last action | Maintainer · days | Maintainer's next step |
| --- | --- | --- | --- | --- |
| [ruby/ruby#19681](https://github.com/ruby/ruby/pull/19681) | RUBY19681 | Thomas 12-08 | tekknolagi · 11 | Review the new register-allocation head. [12-03 warning](https://github.com/ruby/ruby/pull/19681#issuecomment-7388967339): no pasted LLM output. Thomas owns any future wording. No technical question outstanding. |
| [rack/rack#2557](https://github.com/rack/rack/pull/2557) | RK3 | Thomas 11-30 | jeremyevans · 14 | Recheck `e348e55` after the 11-29 approval and 11-30 private constant request. |
| [ruby/ruby#20261](https://github.com/ruby/ruby/pull/20261) | BT1 | Thomas 11-30 | nobu · 14 | Review backtraces after our answer. NUL rejection moved to #20302. |
| [marcoroth/herb#2892](https://github.com/marcoroth/herb/issues/2892) | none | marcoroth 11-30 | marcoroth · 14 | Review [#3008](https://github.com/marcoroth/herb/pull/3008) for comment whitespace. |
| [Shopify/ruby#1131](https://github.com/Shopify/ruby/issues/1131) | none | XrXr 11-17 | XrXr · 27 | Track rebound `super` alongside Bug #22562. No ask. |
| [sparklemotion/sqlite3-ruby#769](https://github.com/sparklemotion/sqlite3-ruby/pull/769) | DRV1 | flavorjones 11-13 | flavorjones · 31 | Review UTF-8 binding. The account's review acknowledgment was automated. |
| [sparklemotion/sqlite3-ruby#770](https://github.com/sparklemotion/sqlite3-ruby/pull/770) | DRV2 | Thomas 11-15 | flavorjones · 32 | Review row sizing. Both promised rebases are done: each head is one commit ahead of [#773](https://github.com/sparklemotion/sqlite3-ruby/pull/773)'s merge. |
| [sparklemotion/nokogiri#3759](https://github.com/sparklemotion/nokogiri/pull/3759) | NOKO3759 | flavorjones 11-05 | flavorjones · 39 | Review the fragment `children` change as offered. |
| [trailblazer/cells-rails#75](https://github.com/trailblazer/cells-rails/pull/75) | CELLS75 | Thomas 11-05 | apotonick · 39 | Review NavigationHelper. We answered the Lowrail question and offered CI help if wanted. |
| [rack/rack#2550](https://github.com/rack/rack/pull/2550) | RACK2550 | Thomas 11-25 | jeremyevans · 40 | Recheck the later push. Approval was 11-04. |
| [ruby/ruby#19492](https://github.com/ruby/ruby/pull/19492) | RUBY19492 | Thomas 11-15 | k0kubun · 53 | Recheck the YJIT counter after pushes following 10-22 approval. |

### No direct maintainer response

Thomas made the last action in each row. CI covers reported head checks only. A dash means no checks returned. Skips and cancellations are not passes. The next step belongs to the repository's maintainers unless noted.

| Item | Queue | Last (Thomas) | Days open | CI | Next |
| --- | --- | --- | ---: | --- | --- |
| [Shopify/tapioca#2748](https://github.com/Shopify/tapioca/pull/2748) | TAP2748 | 11-18 | 55 | passed | Review Configurable reflection and add the bugfix label. |
| [rails/importmap-rails#336](https://github.com/rails/importmap-rails/pull/336) | IMP336 | 11-18 | 53 | passed | Review: Cache the modulepreload tags of an entry point and build them with fewer objects |
| [rubocop/rubocop-performance#550](https://github.com/rubocop/rubocop-performance/pull/550) | RCP550 | 11-18 | 53 | – | Review: Mark Performance/ChainArrayAllocation as unsafe and document ownership |
| [rubocop/rubocop-performance#551](https://github.com/rubocop/rubocop-performance/pull/551) | RCP551 | 11-18 | 53 | – | Review: [Fix #471] Preserve RedundantStringChars autocorrection boundaries |
| [tzinfo/tzinfo#171](https://github.com/tzinfo/tzinfo/pull/171) | TZ2 | 11-05 | 53 | – | Review: Decode signed 64-bit zoneinfo transition times directly |
| [rubocop/rubocop-performance#552](https://github.com/rubocop/rubocop-performance/pull/552) | RCP552 | 10-22 | 53 | – | Review: Clarify Performance/Casecmp Unicode and ASCII safety |
| [Shopify/ruby#1095](https://github.com/Shopify/ruby/issues/1095) | none | 11-03 | 41 | n/a | Triage: ZJIT: Rest parameter copies a caller-built splat array that the interpreter reuses |
| [rails/rails#59565](https://github.com/rails/rails/pull/59565) | PR59565 | 11-15 | 41 | passed | Review: Hint at casts when PostgreSQL rejects a bind parameter after a type name or IS |
| [ruby-i18n/i18n#763](https://github.com/ruby-i18n/i18n/pull/763) | I18N763 | 11-18 | 41 | – | Review: Skip the String comparison when a fallback hits the requested locale |
| [ruby-i18n/i18n#764](https://github.com/ruby-i18n/i18n/pull/764) | I18N764 | 11-18 | 41 | – | Review: Avoid wrapping scalar defaults in an Array in Fallbacks#extract_non_symbol_default! |
| [ruby-i18n/i18n#765](https://github.com/ruby-i18n/i18n/pull/765) | I18N765 | 11-18 | 41 | – | Review: Build the fallback options without a keyword Hash |
| [getlago/lago-expression#91](https://github.com/getlago/lago-expression/pull/91) | LAGO91 | 11-03 | 41 | – | Review: Allow building on Ruby 4.1 |
| [Shopify/ruby#1101](https://github.com/Shopify/ruby/issues/1101) | none | 11-03 | 41 | n/a | Triage: YJIT/ZJIT: Hash.new skips a call-site refinement of Hash#initialize |
| [ruby-i18n/i18n#766](https://github.com/ruby-i18n/i18n/pull/766) | I18N766 | 11-18 | 41 | – | Review: Check for Fiber storage once in I18n.config |
| [rails/propshaft#289](https://github.com/rails/propshaft/pull/289) | PSH289 | 11-03 | 41 | passed | Review: Compute logical paths without Pathname#relative_path_from |
| [rails/rails#59622](https://github.com/rails/rails/issues/59622) | none | 11-04 | 40 | n/a | Triage overridden primary keys. |
| [scenic-views/scenic#466](https://github.com/scenic-views/scenic/issues/466) | none | 11-04 | 40 | n/a | Triage: Reverting view migrations fails on Rails main: CommandRecorder#record now takes args and kwargs |
| [shioyama/mobility#692](https://github.com/shioyama/mobility/issues/692) | none | 11-05 | 39 | n/a | Review [#693](https://github.com/shioyama/mobility/pull/693) for translated queries. |
| [chaadow/active_record-acts_as#61](https://github.com/chaadow/active_record-acts_as/issues/61) | none | 11-05 | 39 | n/a | Triage: Rails main: gem fails to load, and `where` skips the `where!` override |
| [discourse/discourse#45658](https://github.com/discourse/discourse/pull/45658) | DS1 | 11-05 | 39 | 16 passed, 4 skipped, 1 cancelled | Review: Scope Category#category_channels to the category's channels |
| [ClosureTree/with_advisory_lock#149](https://github.com/ClosureTree/with_advisory_lock/issues/149) | none | 11-05 | 39 | n/a | Decide with #150 on transaction-level locks. |
| [ClosureTree/with_advisory_lock#150](https://github.com/ClosureTree/with_advisory_lock/pull/150) | WAL150 | 11-26 | 39 | – | Review: Hold transaction-level try locks until the transaction ends on Rails 8.2+ |
| [ruby/ruby-bench#569](https://github.com/ruby/ruby-bench/pull/569) | RB569 | 11-18 | 39 | passed | Review: Record the marking time of each minor and major GC in harness-gc |
| [ruby/ruby-bench#570](https://github.com/ruby/ruby-bench/pull/570) | RB570 | 11-18 | 39 | passed | Review: Print GC harness averages without truncating them |
| [ruby/ruby-bench#571](https://github.com/ruby/ruby-bench/pull/571) | RB571 | 11-14 | 39 | passed | Review: Run lobsters with a fixed clock |
| [tzinfo/tzinfo#175](https://github.com/tzinfo/tzinfo/pull/175) | TZ1 | 11-05 | 39 | – | Review: Return early from TimezoneTransition#== for the same object |
| [ruby/ruby-bench#574](https://github.com/ruby/ruby-bench/pull/574) | RB-PV | 11-18 | 38 | passed | Review: Test significance across processes with --runs |
| [ruby/ruby-bench#575](https://github.com/ruby/ruby-bench/pull/575) | RBW1 | 11-18 | 38 | passed | Review: Add a blog benchmark that writes |
| [rmosolgo/graphql-ruby#5908](https://github.com/rmosolgo/graphql-ruby/pull/5908) | GQ1 | 11-18 | 26 | passed | Review: Cache Warden type and field lookups by name |
| [ruby/ruby#20169](https://github.com/ruby/ruby/pull/20169) | ZSV1 | 11-27 | 19 | Windows timeout | Review ZJIT ivar profiling. |
| [Shopify/ruby#1133](https://github.com/Shopify/ruby/issues/1133) | none | 11-25 | 19 | n/a | Decide whether to close: [k0kubun's commit](https://github.com/k0kubun/ruby/commit/419ef6f92bcc0a6b573da5aec24d4f793c65f20d) keeps the keyword Hash for forwarding on headline13–17. Headline18 passes the original args. Source checked only. |
| [coorasse/cancancan#941](https://github.com/coorasse/cancancan/pull/941) | CC1 | 11-27 | 19 | – | Review: Allocate less when a rule is defined |
| [inertiajs/inertia-rails#449](https://github.com/inertiajs/inertia-rails/pull/449) | INRP1 | 11-27 | 18 | passed | Review: Ask prop types for their flags without `try` |
| [ruby/uri#276](https://github.com/ruby/uri/pull/276) | UR1 | 11-28 | 17 | – | Review: Decode URI components with cgi/escape |
| [ruby/ruby#20266](https://github.com/ruby/ruby/pull/20266) | SHK1 | 11-27 | 17 | 138 passed, 1 skipped | Review: Fix shareable constant hash literals with keys after `**` in prism |
| [ruby/ruby#20267](https://github.com/ruby/ruby/pull/20267) | URF1 | 11-27 | 17 | 138 passed, 1 skipped | Review: Continue the method search after an unused module refinement in resolve_refined_method |
| [Shopify/rubydex#1111](https://github.com/Shopify/rubydex/pull/1111) | RDX1 | 11-30 | 14 | 2 passed, 1 skipped | Review: Exclude anonymous namespaces from dead code candidates |
| [Shopify/rubydex#1112](https://github.com/Shopify/rubydex/pull/1112) | RDX2 | 11-30 | 14 | 2 passed, 1 skipped | Review: Index arguments of the call shorthand foo.(arg) |
| [Shopify/rubydex#1113](https://github.com/Shopify/rubydex/pull/1113) | RDX3 | 11-30 | 14 | 2 passed, 1 skipped | Wait for #1116, then we rebase the mixin references. |
| [Shopify/rubydex#1115](https://github.com/Shopify/rubydex/pull/1115) | RDX5 | 11-30 | 14 | 2 passed, 1 skipped | Review: Index explicitly passed files without a Ruby extension |
| [Shopify/rubydex#1116](https://github.com/Shopify/rubydex/pull/1116) | RDX8 | 11-30 | 14 | 2 passed, 1 skipped | Review mixin name locations first. |
| [Shopify/rubydex#1117](https://github.com/Shopify/rubydex/issues/1117) | none | 11-30 | 14 | n/a | Triage: Constant read stays unresolved inside a deeper compact namespace |
| [Shopify/rubydex#1118](https://github.com/Shopify/rubydex/pull/1118) | RDX7 | 11-30 | 14 | 2 passed, 1 skipped | Wait for #1116, then we rebase dynamic mixin arguments. |
| [ruby/ruby#20302](https://github.com/ruby/ruby/pull/20302) | PEV1 | 11-30 | 14 | 138 passed, 1 skipped, 1 neutral | Review: Reject a NUL byte in the file name of eval with Prism |
| [Shopify/rubydex#1119](https://github.com/Shopify/rubydex/pull/1119) | RDX9 | 11-30 | 14 | 2 passed, 1 skipped | Review: Detach every reference sharing a name when unresolving dependents |
| [basecamp/thruster#167](https://github.com/basecamp/thruster/pull/167) | THR167 | 12-01 | 14 | – | Human review of release flags. Only Copilot approved, before the push. |
