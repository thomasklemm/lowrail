# rubydex-rails

[rubydex](https://github.com/Shopify/rubydex) lists constants nothing references. In a Rails app most of those are used
by convention: migrations, tests, controllers reached through routes, helpers, associations, policies. rubydex-rails
reads those conventions statically, without booting the app, and feeds them to the rubydex graph as references, so
the remaining candidates are worth a look.

```sh
cd my-rails-app
rubydex-rails            # dead code candidates after Rails conventions
rubydex-rails --rules    # which constants each convention marks as used
```

From Ruby:

```ruby
graph = Rubydex::Graph.configure_for_workspace(root)
graph.index_workspace
graph.resolve
RubydexRails.documents(graph, root).each { |uri, source| graph.index_source(uri, source, "ruby") }
graph.resolve
graph.dead_code_candidates
```

Each convention becomes one document, `rails-addon:///RULE`, listing fully qualified constants. Only constants the
graph already declares are listed.

| Rule | Marks as used |
| --- | --- |
| migrations | classes under `db/*migrat*/` and `db/seeds` |
| tests | classes in `test/**/*_test.rb` and `spec/**/*_spec.rb` |
| mailer_previews, channels, mailboxes, generators | classes in their Rails directories |
| helpers | modules in `app/helpers` (unless `include_all_helpers = false`) |
| routes | controllers named by `resources`, `resource`, `namespace`, `scope module:`, `controller`, `"a#b"` targets, `devise_for controllers:` and `draw` |
| associations | `class_name:` or the class inferred from the association name, looked up through the lexical nesting; polymorphic and `through:` associations are skipped |
| validators | `validates ..., custom: true` → `CustomValidator` |
| class_names | `constantize`, `const_get`, `class_name:`/`job_class:` strings and qualified constant strings |
| config_names | `class:`, `job_class:`, `class_name:` keys in `config/**/*.yml` |
| templates | constants read inside ERB, HAML, Slim, Jbuilder, Builder and RABL templates |
| companions | policies, dashboards, serializers, decorators and presenters whose model or controller exists |
| rubocop | custom cops enabled in `.rubocop*.yml` |
| boot | the application class, `APP_PATH`, `ClassMethods` of concerns |

Rules apply to the app and to engines or plugins inside it (`engines/*/app`, `plugins/*/test`); `vendor/`,
`node_modules/` and `tmp/` are skipped. Literal rules in `config/initializers/inflections.rb` are applied.
