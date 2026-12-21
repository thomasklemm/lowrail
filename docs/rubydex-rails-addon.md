# Design note: a Rails add-on for rubydex's dead-code query (2026-11-30)

Lowrail design note, not an upstream proposal. About 80% of the 12,681 dead-constant candidates in the
[rubydex census](upstream/rubydex-census.md) are classes and constants that Rails, its test runners or gems reach by
convention: migrations, tests, controllers, jobs, mailers, helpers, channels, validators, policies, serializers,
`class_name:` strings, symbols. Rubydex's core should stay a Ruby index (its maintainers declined gem-specific
behaviour in the core, #997 and #958), so this knowledge belongs in an add-on that only uses the public Ruby API.

## Mechanism

The add-on runs after `Graph#index_workspace` and before `Graph#resolve`, and adds synthetic Ruby documents through
`Graph#index_source(uri, source, "ruby")`. Each document is ordinary Ruby that contains the references Rails would make
at runtime, so the core needs no new concept:

```ruby
# rails-addon:///routes  (generated from config/routes.rb)
PostsController
Admin::UsersController
# rails-addon:///zeitwerk  (namespaces implied by directories)
module Captain; end
module Redis; end
```

* **One URI per source** under a `rails-addon:` scheme, so a changed input re-indexes exactly one document,
  `Graph#delete_document` removes it, and every synthetic reference is visibly attributed (go to definition on such a
  reference shows the generated document, not app code).
* **No app boot, no autoloading, no on_load hooks.** Everything is read from source and config files, as
  rubydex itself does; Lowrail's lazy-loading rule holds. Where a fact needs runtime state (routes drawn by a gem
  engine, a dynamic `class_name`), the add-on skips it instead of guessing.
* **Entry points are references.** Migrations, test files and job classes are "used" by Rails; the add-on writes one
  reference per such class into `rails-addon:///entry_points`. This keeps `dead_code_candidates` unchanged in the core.

## Sources, in order of yield on the census

| Source | Census candidates | Rule |
| --- | ---: | --- |
| `db/migrate`, `db/post_migrate`, other migration paths from `config/database.yml` | 6,297 + 207 | every top-level class in a migration file |
| `test/**/*_test.rb`, `spec/**/*_spec.rb`, `test/support`, `spec/support` | 2,249 | every class in a test file; helpers included from `test_helper`/`rails_helper` |
| `config/routes.rb` (`resources`, `resource`, `namespace`, `scope module:`, `controller:`, `to: "a#b"`) | 1,162 | the controller class for each route; skip routes built in loops |
| Zeitwerk directory namespaces | the Todo bugs (RDX6, lead) | `module X; end` for each directory under an autoload root that has no `x.rb` |
| jobs, mailers, channels, helpers, mailboxes, components | 397 | conventions by directory: `helper :all`, `ApplicationCable`, mailer previews |
| `config/recurring.yml`, `config/sidekiq*.yml`, `schedule.rb` | part of jobs | the `class:` values |
| `class_name: "Foo"`, `through:`/`source:` with inferred classes, `has_many :users` | 194 strings + symbols | the class name Active Record infers |
| `validates :x, email: true`, Pundit `authorize`, serializers by model name | part of "other" | `EmailValidator`, `PostPolicy`, `PostSerializer` |
| Administrate `app/dashboards`, Pundit `app/policies`, `.rubocop.yml` cop names | 188 + 32 + 11 in Flow | every class in those directories, every cop the config names |
| Sorbet `T::Enum` values, Concern `ClassMethods`, the application class, `APP_PATH` | small, in every app | read by Sorbet, `ActiveSupport::Concern` and Rails boot |
| Qualified constant names in strings (`"Billing::Invoice"`) and in shell scripts (`rails runner 'Foo.call'`) | small | a string or script token that names an existing constant |
| Discourse `Jobs.enqueue(:foo)`, registries (`register_*`, `"name".camelize`, Temporal activities) | app-specific | out of scope for a general add-on; an app can add its own document |

## Lessons from a first consumer

A dead-code cleanup in a private Rails app (2026-11-30) used this mechanism by hand, booting the app's test
environment to list routes, recurring jobs, registries and association classes, and wrote them into one synthetic
document. It cut that app's candidates by about 80% and left only a few constants for manual review. Three lessons:

* **Keep the add-on out of production.** Rubydex lives in the development and test groups, so a file that requires it
  must not sit under an eager-loaded path (`autoload_lib(ignore:)` or outside `app/` and `lib/`); otherwise
  production boot fails.
* **Delete in rounds.** The query counts references, not reachability, so removing a dead constant can make the
  constants only it used into new candidates.
* **Check persisted names first.** Job classes and serialized class names can live on in a database after their last
  reference is gone; look there before deleting.

## Prototype and results (2026-11-30)

The prototype is [rubydex-rails/](../rubydex-rails/README.md): `RubydexRails.documents(graph, root)` and a
`rubydex-rails` command. It reads only source and config files through Prism, never boots the app, and adds the
documents to the already resolved graph and resolves again. That gives the same candidates as indexing them with the
workspace before the first resolve (checked on pingcrm, writebook and mastodon), so the workspace is indexed once.
Its rules are the table above minus the Zeitwerk namespaces and app-specific registries. They also apply to engines
and plugins inside the app (`engines/*/app`, `plugins/*/test`), and an isolated engine's routes
(`X::Engine.routes.draw` plus `isolate_namespace X`) resolve under `X::`.

On the 20 census apps with rubydex main c7d71c9, run by
[addon.rb](../bench/upstream/rubydex_census/addon.rb) with raw data in
[addon-2026-11-30-20apps.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rubydex_census/addon-2026-11-30-20apps.tar.gz), candidates fall from
**15,951 to 3,943 (−75.3%)**. No new candidate appears.

| App | Main | With add-on | Removed |
| --- | ---: | ---: | ---: |
| campfire | 180 | 5 | 97% |
| casa | 296 | 19 | 93% |
| chatwoot | 766 | 349 | 54% |
| codetriage | 163 | 8 | 95% |
| discourse | 4,256 | 1,580 | 62% |
| docuseal | 300 | 41 | 86% |
| fizzy-r82 | 569 | 78 | 86% |
| flow | 1,912 | 366 | 80% |
| hackatime | 351 | 15 | 95% |
| lago | 1,974 | 1,132 | 42% |
| lobsters | 225 | 11 | 95% |
| loomio | 1,615 | 71 | 95% |
| mastodon | 1,060 | 107 | 89% |
| pingcrm | 27 | 4 | 85% |
| react-starter-kit | 16 | 1 | 93% |
| real-blog-r4 | 17 | 2 | 88% |
| redprints-cfp | 57 | 21 | 63% |
| sure | 1,930 | 125 | 93% |
| thinkroom | 144 | 2 | 98% |
| writebook-r82 | 93 | 6 | 93% |

Removed per rule (a candidate can count for two): migrations 7,020, tests 3,179, routes 1,310, companions 141,
helpers 118, templates 59, mailer previews 55, class names 40, boot 38, associations 24, channels 17, rubocop 13,
validators 11, config names 8, generators 7, mailboxes 2.

**False negatives** (constants the add-on keeps alive that are dead), audited by hand on a sample of 159 removed
candidates across all rules ([audit](../bench/upstream/rubydex_census/addon-false-negatives.md), on the run before the
fixes below): 166 of 175 rule attributions held. Of the nine wrong ones, one was a real false negative
(`ApplicationCable::Channel` without subclasses); the other eight sat on candidates a second rule correctly kept. All
nine are fixed: template constants now come from Prism's lexer, so words in strings no longer count; strings in
test files no longer name classes; `test/lib/generators` is not a generator; `ApplicationCable::Channel` is only a
base class. The fixture test covers each. Two caveats from the audit: companions held in all 12 lines, but in flow,
loomio and discourse because the app's own code builds the name, not because a gem does; and Rails convention does not
mean reachable (casa has an Action Cable connection and no consumer; empty default helpers stay "used").

**What remains** (3,943): polymorphic `x::NAME` constants 1,543 (39%, such as `self.class::Result` and Administrate's
`ATTRIBUTE_TYPES`), anonymous classes 873 (22%, fixed by #1111), test support 50, and 1,477 others, 238 of them
defined only under `vendor/`. A hand-checked sample of 40 others
([sample](../bench/upstream/rubydex_census/addon-remaining-sample.md)): 14 conventions, 13 vendored or generated,
9 real dead code (for example an exception class never raised, a constant that shadows its parent's and is unused, an
unused enum value), 4 rubydex gaps. All four gaps are already covered: `include` at top level or in a block (#1113),
an extensionless script (#1115), and `class Inner::Leaf` inside `module Outer` where only Zeitwerk defines
`Outer::Inner` (the Todo-nesting case reported on #1101). The conventions are mostly app-specific: Discourse's
`Jobs.enqueue(:sym)` and site-settings YAML (`enum:`, `validator:`), steps found through `Module#constants`, and
class names built with `"Prefix::#{name}".constantize`. Possible next rules, not yet built: a prefix-constantize rule
that keeps the direct children of `Prefix`, `enum:`/`validator:` keys in `site_settings.yml`, STI `type: "X"` strings,
and dropping vendored candidates from the report.

## Where it lives

Decided: **a standalone gem in its own repository**, prepared in Lowrail under `rubydex-rails/` until Thomas
approves the repository, the gem name and the first release. Evidence (rubydex c7d71c9, ruby-lsp v0.27.0.beta5,
ruby-lsp-rails 830e797, spoom 88c3169):

* **Not rubydex core or `rdx dead_code`.** The maintainers declined gem-specific behaviour in the core (#997: "we
  might find ourselves with requests to bake more gem-specific logic"), #958 plans DSL support as registered
  compilers rather than Ruby callbacks, #418 "Explore indexer plugins" was closed, and #1048 called dead-code
  configuration premature. `rdx dead_code` has no hook between indexing and resolving, and `rubydex.toml` rejects
  unknown sections. The only public API needed is `index_source`, `resolve` and `dead_code_candidates`.
* **Not ruby-lsp-rails.** It boots the app (`rails runner`) for every fact it has, which this add-on must not do,
  and only reads the graph.
* **Not Spoom yet.** Spoom's Rails dead-code plugins are callbacks on Spoom's own index; its move to rubydex (#290)
  has no code beyond a WIP branch.
* **Runner-up:** a Ruby LSP add-on file in the same gem. Ruby LSP activates add-ons before its initial indexing, so
  `index_source` in `activate` would reach the graph before resolve (inferred from the source, not run), but Ruby
  LSP has no dead-code view to show the result.
* **Name.** `rubydex-rails` and the alternatives checked are free on rubygems.org, but `rubydex-rails` may read as an
  official Shopify gem; a neutral name is safer. Thomas decides.

## Open questions

* Namespace modules whose members are live (`Activities::AgentCredentials`) are candidates because rubydex counts
  references, not reachability. A consumer filter that drops a namespace with any non-candidate member fits here,
  not in the core.
* Polymorphic constants (`self.class::Result`) are not a Rails convention; they need either a core heuristic or a
  per-app allow list. See the census doc.

## Decision (2026-12-01)

Thomas: the add-on stays internal to Lowrail as the rubydex measuring instrument. No gem release and no offer to
Shopify for now; revisit once the rubydex maintainers have responded to the open PRs.
