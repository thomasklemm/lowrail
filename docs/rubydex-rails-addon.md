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

## Open questions

* Namespace modules whose members are live (`Activities::AgentCredentials`) are candidates because rubydex counts
  references, not reachability. A consumer filter that drops a namespace with any non-candidate member fits here,
  not in the core.
* Polymorphic constants (`self.class::Result`, 11% of candidates) are not a Rails convention; they need either a
  core heuristic or a per-app allow list. See the census doc.
* Where it lives: a separate gem using the Ruby API, or a Ruby LSP add-on that already knows the Rails app. Ruby LSP's
  Rails add-on boots the app for some facts; this one must not.
* Measuring it: rerun the census with the add-on and report the remaining "other" bucket, which is where real dead
  code is.
