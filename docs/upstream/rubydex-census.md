# Rubydex dead-code census (2026-11-30)

Shopify/rubydex's `dead_code_candidates` run on the 17 Lowrail census apps (all 20 in the follow-up below), to find false positives and gaps that a
generic rubydex fix removes. Queue items: [RDX1–RDX8](../../bench/upstream/pr-queue/items). Earlier research:
[rubydex.md](../rubydex.md). The Rails knowledge that does not belong in the rubydex core is sketched in
[rubydex-rails-addon.md](../rubydex-rails-addon.md).

## Setup

* Apps: blog (real-blog-r4), campfire, casa, chatwoot, codetriage, discourse, docuseal, fizzy-r82, lago, lobsters,
  loomio, mastodon, pingcrm, react-starter-kit, redprints-cfp, sure, writebook-r82, each at its `script/corpus` pin,
  fetched with `--source-only --no-overlay` into `.corpus/rdx-APP`. Source only: gems are not indexed, so only
  references from the app's own code count. Core RBS (rbs 4.1.3) is indexed so built-ins aren't candidates.
* What is indexed: [run.rb](../../bench/upstream/rubydex_census/run.rb) passes the app's root directories and
  indexable root files (as `Graph#workspace_paths` does, minus dependencies), plus `bin/*` Ruby scripts, `Rakefile`
  and `Gemfile`, with the app's own `rubydex.toml` exclusions.
* Builds (Ruby 4.0.9, `bundle exec rake compile`): **main** is rubydex main
  [c7d71c9](https://github.com/Shopify/rubydex/commit/c7d71c99fc968b5f5c3eb51e4a09df3bf4cc94bd); **combined** is
  main with the five open PRs #1111–#1115 merged (opening heads); **fix** is combined plus RDX6.
* Raw data: [census-2026-11-30.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rubydex_census/census-2026-11-30.tar.gz) (every candidate
  with its definition locations per app and build, plus the classified combined run);
  [main-vs-combined.txt](../../bench/upstream/rubydex_census/main-vs-combined.txt) and
  [combined-vs-fix.txt](../../bench/upstream/rubydex_census/combined-vs-fix.txt) list every changed candidate.
  Scripts: `run.rb`, `classify.rb`, `categorize.rb`, `diff.rb` in the same directory.

## Totals

| Build | Candidates (17 apps) | Change |
| --- | ---: | --- |
| main | 13,544 | |
| combined (#1111–#1115) | 12,681 | −881 removed, +18 new real candidates from the now-indexed `bin/` scripts (mostly `APP_PATH`, read by Rails' gem code) |
| fix (combined + RDX6) | 12,669 | −12, all Chatwoot `Captain::*` constants |

Attribution of the 881 by reference site (not separate builds, so approximate): #1111 853 (anonymous `Class.new`
and `Module.new`, mostly Discourse specs), #1113 about 17 (`include` inside `RSpec.describe`, `on_load`,
`class_eval` and initializer blocks), #1114 about 9 (`self.class::X`), 2 unexplained. #1112 and #1115 remove none
on these apps. The reviewers' corpus counts differ in scope: Astra 1,392 anonymous candidates across 3,501 Rails
files for #1111; thermos-sol 2,474 files of Lobsters, Rails, RuboCop and RBS.

## Classification of the combined run

[categorize.rb](../../bench/upstream/rubydex_census/categorize.rb) puts each candidate in one category, first match
wins:

| Category | Candidates | What it is |
| --- | ---: | --- |
| rails: migration | 6,297 | `db/migrate`, `db/post_migrate` and seed classes, run by Rails |
| rails: test | 2,249 | test and spec classes and helpers, run by the test runner |
| dynamic | 1,369 | the unqualified name is read through a receiver rubydex can't resolve (`self.class::X`, `klass::X`, `implementation::REQUIRED_SCOPES`): polymorphic constants, live at runtime |
| rails: controller | 1,162 | reached through routes |
| other | 1,108 | none of the above; sampled below |
| rails: job, helper, config, mailer, component, channel, mailbox, plugin, task | 397 | Rails loads them by convention |
| named only in templates, YAML or JavaScript | 99 | views (ERB is not indexed; #1064 adds it), config, front end |

So about 80% are Rails conventions, which a Rails add-on can feed as entry points, and 11% are polymorphic constants.

### Generic false positives and gaps found

* **RDX6, lexical lookup inside a Todo** (built, in review): `class A::B; X = 1; X; end` plus `class A::B::C; end`
  elsewhere, with `A` never defined, leaves `A::B::X` without references. The bare `X` is looked up before the Todo
  `A::B` is promoted, the lookup gives up for the pass, and only the name (shared with `X = 1`) gets resolved, so
  `Graph#constant_references` even shows it as resolved. 12 Chatwoot candidates. #1088 and #1102 don't fix it.
* **RDX7, dynamic mixin arguments** (built): `include Searchable[:title]`, `include M.new(...)` and
  `include Rails.application.routes.url_helpers` are reported as dynamic and dropped, so `M` gets no reference
  (Lobsters `FullTextSearch`). 34 such sites in the 17 apps. Dynamic superclasses already reference their receiver.
* **RDX8, whole-path reference ranges** (built; found by both reviewers on #1113): superclass and mixin references
  span `A::B` instead of `B`, so a Ruby LSP rename turns `include A::B` into `include Renamed`. On main for every
  owned mixin and superclass.
* **Lead, Todo created after a lookup gave up** (not built): `module Top::X; end` in one file and
  `module A::B::C; Top; end` in another (`A` undefined) leave the inner `Top` unresolved. The reference is looked up
  after `A::B::C` resolves but before `Top`'s Todo exists, and the Object fallback concludes Unresolved for the pass.
  Chatwoot: every `Redis::Alfred::*` key read from `Conversations::UnreadCounts::*` (the `Redis` namespace comes from
  the redis gem). Fails on main, #1088 (head 145bbca), #1102 and RDX6. The general fix is "no negative conclusion
  until nothing else can change", the subject of vinistock's drafts #1101/#1102 (idle since 2026-11-10); retrying
  every unresolved lookup would cost every app whose gem constants aren't indexed. Issue draft for Thomas below.
* **Polymorphic constants** (design question, not built): 1,007 of the 1,369 are Lago's per-service `Result` and
  per-mutation `REQUIRED_PERMISSION`, read through `self.class::` in a base class or concern. No static reference
  exists. A dead-code heuristic could keep constants whose unqualified name is read through a dynamic `x::NAME`
  anywhere; whether rubydex wants that is the maintainers' call, so it goes to Thomas as a question, not a PR.
  #1114's approach (resolving `self.class::X` to the defining class) was rejected in review as unsound.

### The rest of "other"

A sample of 30 from "other" with no other textual mention: 18 are conventions the path categories miss (Pundit
policies, Administrate dashboards, `*Serializer`, validators named by `validates`, Rails generators, `APP_PATH`), 3
are the Todo lead above (`Redis::RedisKeys::*`), 9 look like real dead constants (for example
`QifParser::OUTFLOW_TRANSACTION_ACTIONS` in Sure and `CaseContact::TOGGLEABLE_COLUMNS` in CASA; not verified at
runtime). Lobsters' 150 `db/old_migrations` and Lago's 57 `db/clickhouse_migrate` candidates are migrations under
another path. Constants named only in `class_name: "Foo"` strings (194 "string" hits) and in symbols
(`has_many :users`, `Jobs.enqueue(:foo)`) are Rails conventions as well.

## Follow-up: all 20 census apps, and RDX7 measured

The first run missed three of `script/census`'s apps: flow (AixleHQ/flow 6a8b5fd), hackatime (74deec4) and thinkroom
(f7865d0). Same setup and scripts. Raw data:
[census-2026-11-30-20apps.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rubydex_census/census-2026-11-30-20apps.tar.gz) (main on all
20 apps, fix on the three, RDX7 alone on all 20); [main-vs-rdx7.txt](../../bench/upstream/rubydex_census/main-vs-rdx7.txt).
Rerunning main reproduces the first run's 13,544 on the 17 apps exactly.

| Build | flow | hackatime | thinkroom | All 20 apps |
| --- | ---: | ---: | ---: | ---: |
| main | 1,912 | 351 | 144 | 15,951 |
| fix (combined + RDX6) | 1,896 | 348 | 144 | |
| RDX7 alone on main | 1,909 | 351 | 144 | 15,947 |

* **fix**: −20 anonymous `Class.new` and `Module.new` (#1111), −2 read through `self::X` and `self.class::X` in
  Flow (#1114), +3 `APP_PATH` from the now-indexed `bin/rails` (#1115), as in the first run.
* **RDX7** removes 4 candidates and adds none, all false positives: Flow's three Shrine uploaders
  (`include LogoUploader::Attachment(:logo)`) and Lobsters' `FullTextSearch`.
* **Flow's "other" (388)** is almost all convention the path categories miss: 188 Administrate dashboards, 32 Pundit
  policies, 33 Temporal activities, about 100 tool classes looked up by `"name".camelize` (`PersonalTools::*`,
  `InternalTools::*`), provider classes found through a registry (`Trackers::Provider.for`), RuboCop cops named in
  `.rubocop.yml`, validators named by `validates`. A few unreferenced constants (`TriggerFilter::OPERATORS`) look
  really dead. Hackatime and thinkroom have 7 "other" in total: `APP_PATH` and Active Record models named only by
  associations.
* **Namespaces with live members** (design, not a fix): `module Activities; module AgentCredentials; class X` makes
  `Activities::AgentCredentials` a candidate even when `X` is used, because the module itself is never named. 1,124
  of the 15,036 fix-build candidates on the 20 apps have a non-candidate declaration below them, though that count
  also includes classes whose own constants are used only inside them. Rubydex counts references, not reachability,
  on purpose (`dead_code_candidates_counts_references_rather_than_reachability`, and the README; counted with [namespaces.rb](../../bench/upstream/rubydex_census/namespaces.rb)), so this belongs
  in a consumer's filter or the Rails add-on, not in a PR.

## Issue and follow-ups (2026-11-30)

* Gaps found earlier in a private app's cleanup, rechecked here: `self.prepend M` and `self.include M` inside a block
  or `class_eval` leave `M` unreferenced on main and are covered by RDX3 (#1113)
  ([self_mixin.rb](../../bench/upstream/rubydex_census/self_mixin.rb)). `C.include M` and
  `C.class_eval { include M }` reference `M` but add no ancestor to `C` (a lead for resolution, not a dead-code bug).
  A dynamic receiver like `g = G; g::E` is the polymorphic case below. Consumers keep their own `self::X` filtering:
  #1114 is closed.

* Posted as [#1117](https://github.com/Shopify/rubydex/issues/1117) with Thomas's approval, with a repro whose
  constant is reported dead (`module Top::X; Z = 1; end` plus `module A::B::C; Top::X::Z; end`), checked on main
  c7d71c9 with [repros.rb](../../bench/upstream/rubydex_census/repros.rb). File order doesn't change the result; the
  draft's `Top` example isn't a dead-code candidate because `Top::X` already references `Top`.
* On vinistock's order check (#1101) both the RDX6 case and the #1117 case are unrecorded order
  dependences, and RDX6 only moves the dependence (default order right, `Kinds` seed 5 wrong; on #1102 the default
  order is wrong again): [stack-1101](../../bench/upstream/rubydex_census/stack-1101/README.md). RDX6 is dropped,
  and both cases went to #1101 as a [heads-up](https://github.com/Shopify/rubydex/pull/1101#issuecomment-7279435862)
  (repros only; tests on that branch would fail in the default order, so none were offered).
* The polymorphic `x::NAME` question is not raised upstream for now (Thomas: option b). He suggested a separate orb
  to work out a solution later.
