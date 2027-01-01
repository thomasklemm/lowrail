# Upstream inventory · 2026-12-30

**68 open PRs, no merge conflicts, no drafts. Two need a word from Thomas; the others wait on maintainers.** Read from
GitHub on 2026-12-30 between 10:42 and 10:55 UTC: state, comments, reviews, inline threads and CI of every open PR, and
the state of every issue.

The counts and the state of every open Rails PR were read again at 19:06 UTC. The merges of RCM1, BP1 and DJO1
and the openings of DJO2, ATS1, DPR1 and AHH1 were added on 2026-12-31 at 14:55 UTC.

Since October 19: **324 PRs, 191 merged, 65 closed unmerged, 68 open** ([ledger](contributions.md#counts-2026-12-31)).
rails/rails has 122 merged, 31 closed and 15 open. GitHub's own count of merged Rails PRs is 123, because it includes one
from 2012.

## Waiting on us · Thomas writes these himself

| PR | Queue | Open point |
| --- | --- | --- |
| [ruby/ruby#19912](https://github.com/ruby/ruby/pull/19912) | ZS1 | Three inline threads from 2026-12-07 have no reply ([GetCref](https://github.com/ruby/ruby/pull/19912#discussion_r4831739254), [method caching](https://github.com/ruby/ruby/pull/19912#discussion_r4831333073), [RootBoxOnly](https://github.com/ruby/ruby/pull/19912#discussion_r4831384073)). The code is reworked and pushed; XrXr's change request still blocks. |
| [ruby/ruby#19681](https://github.com/ruby/ruby/pull/19681) | RUBY19681 | tekknolagi's [2026-12-03 comment](https://github.com/ruby/ruby/pull/19681#issuecomment-7388967339) asks us not to paste LLM output and has no reply. No code request is open; the PR has no approval. |

## CI

* **Red on two PRs.** [rack/rack#2557](https://github.com/rack/rack/pull/2557) fails three downstream jobs; rack's main fails
  [the same workflow](https://github.com/rack/rack/actions/runs/50085959106). [trailblazer/cells-rails#75](https://github.com/trailblazer/cells-rails/pull/75) has
  [16 failures](https://github.com/trailblazer/cells-rails/actions/runs/42038773640) from outdated dependencies; its
  master has had no CI run since 2024.
* **Not run yet on 18 PRs.** The workflows wait for a maintainer's approval, marked "awaits approval" below, and also
  on [sparklemotion/nokogiri#3759](https://github.com/sparklemotion/nokogiri/pull/3759). A green mark on these PRs covers only checks such as the CLA.
* **Never run on 12 PRs.** Nobody approved the workflows within 30 days, so GitHub marked them failed without starting a
  job, marked "approval expired" below.

## Ruby 4.1: which of our ruby/ruby PRs ship in 4.1.0

**19 of our ruby/ruby PRs ship in 4.1.0; none was reverted.** Ruby 4.1.0 was tagged on 2026-12-25 as `v4.1.0` =
`149c31e378` (also the new `ruby_4_1` branch; the tarball's `revision.h` names the same commit). An earlier
`v4.1.0` tag on `2ed3089e1b` was withdrawn the same morning. Checked with `git merge-base --is-ancestor` against
`149c31e378`. The eight PRs that were open then missed the tag: ZJIT and YJIT changes go to 4.2, and the three bug fixes reach
4.1.x only through a backport. Two more opened on 2026-12-29.

| PRs | State | 4.1.0 |
| --- | --- | --- |
| [#19484](https://github.com/ruby/ruby/pull/19484), [#19485](https://github.com/ruby/ruby/pull/19485), [#19538](https://github.com/ruby/ruby/pull/19538), [#19554](https://github.com/ruby/ruby/pull/19554), [#19586](https://github.com/ruby/ruby/pull/19586), [#19648](https://github.com/ruby/ruby/pull/19648), [#19660](https://github.com/ruby/ruby/pull/19660), [#19678](https://github.com/ruby/ruby/pull/19678), [#19680](https://github.com/ruby/ruby/pull/19680) (`ZWB1`), [#19682](https://github.com/ruby/ruby/pull/19682), [#19699](https://github.com/ruby/ruby/pull/19699), [#19909](https://github.com/ruby/ruby/pull/19909) (`ZNE1`), [#19976](https://github.com/ruby/ruby/pull/19976) (`ZRS1`), [#19982](https://github.com/ruby/ruby/pull/19982) (`OTS1`), [#20172](https://github.com/ruby/ruby/pull/20172) (`TN2`) | merged 10-29 to 11-26 | **in 4.1.0** (already in preview2) |
| [#20782](https://github.com/ruby/ruby/pull/20782) (`LEC1`), [#20266](https://github.com/ruby/ruby/pull/20266) (`SHK1`), [#20302](https://github.com/ruby/ruby/pull/20302) (`PEV1`), [#20169](https://github.com/ruby/ruby/pull/20169) (`ZSV1`) | merged 12-17 to 12-22 | **in 4.1.0** (after preview2) |
| [#19619](https://github.com/ruby/ruby/pull/19619) (`[4.0]` backport of #19554) | merged to `ruby_4_0` | in 4.0.10; 4.1.0 has #19554 |
| [#19620](https://github.com/ruby/ruby/pull/19620) (`[3.4]` backport of #19554) | merged to `ruby_3_4` | on `ruby_3_4`, not in 3.4.9; next 3.4 release |
| [#20261](https://github.com/ruby/ruby/pull/20261) (`BT1`), [#20267](https://github.com/ruby/ruby/pull/20267) (`URF1`), [#20945](https://github.com/ruby/ruby/pull/20945) (`RUC1`) | open bug fixes | not in 4.1.0; 4.2, or 4.1.x by backport |
| [#19487](https://github.com/ruby/ruby/pull/19487), [#19492](https://github.com/ruby/ruby/pull/19492) (YJIT); [#19659](https://github.com/ruby/ruby/pull/19659), [#19681](https://github.com/ruby/ruby/pull/19681), [#19912](https://github.com/ruby/ruby/pull/19912) (`ZS1`) (ZJIT) | open | not in 4.1.0; 4.2 |
| [#21292](https://github.com/ruby/ruby/pull/21292) (`BP1`) | merged 12-31 to `ruby_4_1` | backport of another author's ZJIT fix; not in 4.1.0, next 4.1 release |
| [#21295](https://github.com/ruby/ruby/pull/21295) (`CME1`) | open bug fix | 4.2, or 4.1.x by backport |

## Waiting on maintainers

### Maintainers have responded

| PR | Queue | Last maintainer action | Next step |
| --- | --- | --- | --- |
| [ruby/ruby#19912](https://github.com/ruby/ruby/pull/19912) | ZS1 | XrXr requested changes 12-08 | Re-review after the requested split; #20782 merged on 12-17 |
| [ruby/ruby#19681](https://github.com/ruby/ruby/pull/19681) | RUBY19681 | tekknolagi commented 12-03 | Review |
| [ruby/ruby#20261](https://github.com/ruby/ruby/pull/20261) | BT1 | nobu asked 11-30, answered the same day | Review |
| [rack/rack#2557](https://github.com/rack/rack/pull/2557) | RK3 | jeremyevans approved 11-29; his 11-30 request is done | Merge or recheck |
| [ruby/ruby#19659](https://github.com/ruby/ruby/pull/19659) | RUBY19659 | XrXr requested changes 11-24 | Re-review the rewritten argument planner |
| [sparklemotion/nokogiri#3759](https://github.com/sparklemotion/nokogiri/pull/3759) | NOKO3759 | flavorjones promised a review 11-05 | Review; rebased 12-19 |
| [trailblazer/cells-rails#75](https://github.com/trailblazer/cells-rails/pull/75) | CELLS75 | apotonick asked 11-05, answered the same day | Review |
| [rack/rack#2550](https://github.com/rack/rack/pull/2550) | RACK2550 | jeremyevans approved 11-04 | Recheck the later push, merge |
| [ruby/ruby#19487](https://github.com/ruby/ruby/pull/19487) | RUBY19487 | k0kubun approved 10-22 | Recheck the later commits, merge |
| [ruby/ruby#19492](https://github.com/ruby/ruby/pull/19492) | RUBY19492 | k0kubun approved 10-22 | Merge |

### No maintainer response yet

| PR | Queue | Opened | CI | Change |
| --- | --- | --- | --- | --- |
| [Shopify/tapioca#2748](https://github.com/Shopify/tapioca/pull/2748) | TAP2748 | 2026-10-20 | approval expired | Avoid loading unused ActiveSupport::Configurable during reflection |
| [rails/importmap-rails#336](https://github.com/rails/importmap-rails/pull/336) | IMP336 | 2026-10-22 | passed | Cache the modulepreload tags of an entry point and build them with fewer objects |
| [rubocop/rubocop-performance#550](https://github.com/rubocop/rubocop-performance/pull/550) | RCP550 | 2026-10-22 | approval expired | Mark Performance/ChainArrayAllocation as unsafe and document ownership |
| [rubocop/rubocop-performance#551](https://github.com/rubocop/rubocop-performance/pull/551) | RCP551 | 2026-10-22 | approval expired | [Fix #471] Preserve RedundantStringChars autocorrection boundaries |
| [rubocop/rubocop-performance#552](https://github.com/rubocop/rubocop-performance/pull/552) | RCP552 | 2026-10-22 | approval expired | Clarify Performance/Casecmp Unicode and ASCII safety |
| [getlago/lago-expression#91](https://github.com/getlago/lago-expression/pull/91) | LAGO91 | 2026-11-03 | approval expired | fix(ruby): allow building on Ruby 4.1 |
| [rails/propshaft#289](https://github.com/rails/propshaft/pull/289) | PSH289 | 2026-11-03 | passed | Compute logical paths without Pathname#relative_path_from |
| [rails/rails#59565](https://github.com/rails/rails/pull/59565) | PR59565 | 2026-11-03 | passed | Hint at casts when PostgreSQL rejects a bind parameter after a type name or IS |
| [ruby-i18n/i18n#763](https://github.com/ruby-i18n/i18n/pull/763) | I18N763 | 2026-11-03 | approval expired | Skip the String comparison when a fallback hits the requested locale |
| [ruby-i18n/i18n#764](https://github.com/ruby-i18n/i18n/pull/764) | I18N764 | 2026-11-03 | approval expired | Avoid wrapping scalar defaults in an Array in Fallbacks#extract_non_symbol_default! |
| [ruby-i18n/i18n#765](https://github.com/ruby-i18n/i18n/pull/765) | I18N765 | 2026-11-03 | approval expired | Build the fallback options without a keyword Hash |
| [ruby-i18n/i18n#766](https://github.com/ruby-i18n/i18n/pull/766) | I18N766 | 2026-11-03 | approval expired | Check for Fiber storage once in I18n.config |
| [discourse/discourse#45658](https://github.com/discourse/discourse/pull/45658) | DS1 | 2026-11-05 | awaits approval | FIX: Scope Category#category_channels to the category's channels |
| [ruby/ruby-bench#569](https://github.com/ruby/ruby-bench/pull/569) | RB569 | 2026-11-05 | passed | Record the marking time of each minor and major GC in harness-gc |
| [ruby/ruby-bench#570](https://github.com/ruby/ruby-bench/pull/570) | RB570 | 2026-11-05 | passed | Print GC harness averages without truncating them |
| [ruby/ruby-bench#571](https://github.com/ruby/ruby-bench/pull/571) | RB571 | 2026-11-05 | passed | Run lobsters with a fixed clock |
| [tzinfo/tzinfo#175](https://github.com/tzinfo/tzinfo/pull/175) | TZ1 | 2026-11-05 | approval expired | Return early from TimezoneTransition#== for the same object |
| [ruby/ruby-bench#574](https://github.com/ruby/ruby-bench/pull/574) | RB-PV | 2026-11-06 | passed | Test significance across processes with --runs |
| [ruby/ruby-bench#575](https://github.com/ruby/ruby-bench/pull/575) | RBW1 | 2026-11-06 | passed | Add a blog benchmark that writes |
| [rmosolgo/graphql-ruby#5908](https://github.com/rmosolgo/graphql-ruby/pull/5908) | GQ1 | 2026-11-18 | passed | Cache Warden type and field lookups by name |
| [coorasse/cancancan#941](https://github.com/coorasse/cancancan/pull/941) | CC1 | 2026-11-25 | approval expired | Allocate less when a rule is defined |
| [ruby/ruby#20267](https://github.com/ruby/ruby/pull/20267) | URF1 | 2026-11-27 | passed | Continue the method search after an unused module refinement in resolve_refined_method |
| [ruby/uri#276](https://github.com/ruby/uri/pull/276) | UR1 | 2026-11-27 | approval expired | Decode URI components with cgi/escape |
| [Shopify/rubydex#1111](https://github.com/Shopify/rubydex/pull/1111) | RDX1 | 2026-11-30 | awaits approval | Exclude anonymous namespaces from dead code candidates |
| [Shopify/rubydex#1112](https://github.com/Shopify/rubydex/pull/1112) | RDX2 | 2026-11-30 | awaits approval | Index the call shorthand foo.(arg) |
| [Shopify/rubydex#1113](https://github.com/Shopify/rubydex/pull/1113) | RDX3 | 2026-11-30 | awaits approval | Reference mixin arguments outside a class or module body |
| [Shopify/rubydex#1115](https://github.com/Shopify/rubydex/pull/1115) | RDX5 | 2026-11-30 | awaits approval | Index explicitly passed files without a Ruby extension |
| [Shopify/rubydex#1116](https://github.com/Shopify/rubydex/pull/1116) | RDX8 | 2026-11-30 | awaits approval | Point superclass and mixin references at the constant's name |
| [Shopify/rubydex#1118](https://github.com/Shopify/rubydex/pull/1118) | RDX7 | 2026-11-30 | awaits approval | Index the expressions in dynamic mixin arguments |
| [Shopify/rubydex#1119](https://github.com/Shopify/rubydex/pull/1119) | RDX9 | 2026-11-30 | awaits approval | Detach every reference sharing a name when unresolving dependents |
| [basecamp/thruster#167](https://github.com/basecamp/thruster/pull/167) | THR167 | 2026-11-30 | awaits approval | Strip symbol tables from release binaries |
| [ruby/ruby#20945](https://github.com/ruby/ruby/pull/20945) | RUC1 | 2026-12-19 | passed | Keep defined_class when an active refinement undefines a module method |
| [Shopify/rubydex#1134](https://github.com/Shopify/rubydex/pull/1134) | RDX13 | 2026-12-29 | awaits approval | Don't index a constant below a dynamic path as a lexical one |
| [discourse/discourse#48835](https://github.com/discourse/discourse/pull/48835) | DSC2 | 2026-12-29 | awaits approval | FIX: Prevent moving posts to a message from failing on Ruby 4.1 |
| [ruby/ruby#21295](https://github.com/ruby/ruby/pull/21295) | CME1 | 2026-12-29 | passed | Keep the method entry alive while arguments are set up |
| [rubygems/rubygems.org#7179](https://github.com/rubygems/rubygems.org/pull/7179) | RGW1 | 2026-12-29 | passed | Don't check for the Ruby 2 keywords flag in NotifyWebHookJob |
| [Shopify/rubydex#1135](https://github.com/Shopify/rubydex/pull/1135) | RDX14 | 2026-12-30 | awaits approval | Index RBS class and module aliases |
| [Shopify/rubydex#1136](https://github.com/Shopify/rubydex/pull/1136) | RDX16 | 2026-12-30 | awaits approval | Count every use of a name in a document |
| [Shopify/rubydex#1137](https://github.com/Shopify/rubydex/pull/1137) | RDX15 | 2026-12-30 | awaits approval | Report a dynamic constant path once |
| [rails/rails#61237](https://github.com/rails/rails/pull/61237) | RLC1 | 2026-12-30 | running | Restore `Rails.application.reloaders.push` |
| [rails/rails#61238](https://github.com/rails/rails/pull/61238) | TCB1 | 2026-12-30 | running | Don't escape a tag builder's block twice when it also has content |
| [rails/rails#61239](https://github.com/rails/rails/pull/61239) | FRJ1 | 2026-12-30 | running | Call an overridden `attributes=` in `from_json` |
| [rails/rails#61241](https://github.com/rails/rails/pull/61241) | UFC1 | 2026-12-30 | running | Accept unlinked files in Active Storage |
| [rails/rails#61242](https://github.com/rails/rails/pull/61242) | SEL1 | 2026-12-30 | running | Log errors in streamed templates again |
| [rails/rails#61244](https://github.com/rails/rails/pull/61244) | CMN1 | 2026-12-30 | running | Keep cache hits for objects that share a cache key |
| [rails/rails#61245](https://github.com/rails/rails/pull/61245) | AJC1 | 2026-12-30 | running | Send `as: :json` test requests without params as JSON again |
| [rails/rails#61246](https://github.com/rails/rails/pull/61246) | RLL1 | 2026-12-30 | running | Fix the locals of a renderable object rendered in a controller |
| [rails/rails#61251](https://github.com/rails/rails/pull/61251) | TRX1 | 2026-12-30 | running | Restore record-specific hidden input ids for Trix |
| [rails/rails#61252](https://github.com/rails/rails/pull/61252) | RHM1 | 2026-12-30 | running | Don't let changes to `request.host` change the request |
| [rails/rails#61253](https://github.com/rails/rails/pull/61253) | SLI1 | 2026-12-30 | running | Don't require `in_editor` in Action Text partials with strict locals |
| [rails/rails#61269](https://github.com/rails/rails/pull/61269) | CSL1 | 2026-12-30 | running | Respect a controller's own `log_warning_on_csrf_failure` |
| [rails/rails#61270](https://github.com/rails/rails/pull/61270) | CER1 | 2026-12-30 | running | Drop an item's output when its partial returns early |
| [rails/rails#61301](https://github.com/rails/rails/pull/61301) | DJO2 | 2026-12-31 | running | Return a relation from `limit` on ordered `disable_joins` associations |
| [karafka/karafka#3768](https://github.com/karafka/karafka/pull/3768) | KFK1 | 2026-12-30 | awaiting approval | Accept the job in KarafkaAdapter#stopping? |
| [ruby-shoryuken/shoryuken#1315](https://github.com/ruby-shoryuken/shoryuken/pull/1315) | SRY1 | 2026-12-30 | running | Accept the job in ShoryukenAdapter#stopping? |
| [byroot/activerecord-typedstore#116](https://github.com/byroot/activerecord-typedstore/pull/116) | ATS1 | 2026-12-31 | awaits approval | Define the store's attribute methods again on Rails 8.2 |
| [drapergem/draper#969](https://github.com/drapergem/draper/pull/969) | DPR1 | 2026-12-31 | awaits approval | Keep records decorated in jobs on Rails 8.2 |
| [active-hash/active_hash#353](https://github.com/active-hash/active_hash/pull/353) | AHH1 | 2026-12-31 | awaits approval | Support assigning and querying ActiveHash records on Rails 8.2 |

### Open issues

| Issue | Opened | State |
| --- | --- | --- |
| [rails/rails#61208](https://github.com/rails/rails/issues/61208) | 2026-12-30 | A contributor wants to take it |
| [rails/rails#61155](https://github.com/rails/rails/issues/61155) | 2026-12-29 | A contributor is working on the fix |
| [Shopify/rubydex#1117](https://github.com/Shopify/rubydex/issues/1117) | 2026-11-30 | No response |
| [Shopify/ruby#1133](https://github.com/Shopify/ruby/issues/1133) | 2026-11-25 | No response |
| [shioyama/mobility#692](https://github.com/shioyama/mobility/issues/692) | 2026-11-05 | No response |
| [chaadow/active_record-acts_as#61](https://github.com/chaadow/active_record-acts_as/issues/61) | 2026-11-05 | No response |
| [Shopify/ruby#1095](https://github.com/Shopify/ruby/issues/1095) | 2026-11-03 | No response |
