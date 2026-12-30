# Rails 8.1 against main, the rest

The areas that `../siblings_1230` left out. Each script calls the same ordinary code on 8-1-stable `67d2846e2d`
(`stable`) and Rails main `f9c05d0874` (`base`) on Ruby 4.1.0 and prints one line per case. `compare.sh SCRIPT` runs one on
both and prints the difference; with `EXTRA=CHECKOUT` it also runs a fix. `differences.py SCRIPT` prints only the cases
with a different outcome.

**One new bug: CER1.** A partial that stops with `return` leaves its markup in the page when it is rendered for a
collection.

| Script | What it calls | Result |
|---|---|---|
| `collections.rb` | partials of a collection against the same partials one by one, 244 cases | CER1 |
| `signatures.rb` | `HashWithIndifferentAccess`, `mount`, `namespace`, `scope`, `resources`, the verbs, 3,477 cases | only `transform_keys(a: :x)`, which main fixes on purpose |
| `reversals.rb` | `CommandRecorder`, migrations from 4.2 to 8.1 run up and down on SQLite, `Relation#merge`, `except`, `only`, 1,888 cases | every migration that ran leaves the same schema; main fixes the reversal of `if_exists` and of constraints without an expression, and `WITH RECURSIVE` |
| `counters.rb`, `cache_sequences.rb`, `cache_edges.rb` | the cache stores | nothing beyond CMN1, CRM1 and CVW1 |
| `route_helpers.rb`, `polymorphic.rb` | route helpers, 368,940 calls twice; polymorphic helpers, `direct`, `resolve`, engines, 6,172 cases | an id of `false` raises `NoMethodError` instead of `UrlGenerationError` or `TypeError` |
| `components.rb` | `render` with 26 components, layouts for other formats, streaming, 5,901 cases | RLL1 and RIN1 show up as controls; nothing else |
| `integration.rb` | verbs, params, `as:`, headers, redirects, 3,904 requests | AJC1; the rest is below |
| `fragment_logging.rb` | `enable_fragment_cache_logging` on a controller | ignored on 8.1 and main alike |

## Recorded, not built

* `enable_fragment_cache_logging` on one controller does nothing: only the value on `ActionController::Base` counts, on
  8.1 and main. Only log lines are affected, and Rails generates the setting for the whole app.
* `establish_connection` with the same configuration keeps the open connection on main, so a second
  `database: ":memory:"` still has the old tables. 8.1 opens a new one. Known upstream: rails/rails#59028, with #59029
  and #59135 open.
* `CommandRecorder#record` and `#inverse_of` are private and take keyword arguments separately. Deliberate and in the
  CHANGELOG. scenic and fx have adapted.
* `get path, params:, as: :json` is a real GET with a query string on main, no longer a POST with an override header, so
  numbers arrive as strings. The CHANGELOG describes params in the query string. `params: [1, 2]` raises `NoMethodError`.
* A helper called with `""` as id raises on main when its route has a default format; 8.1 gives a path with an empty segment.
* Cache: `write_multi` on Redis returns true or false, and false when `unless_exist` skips a key; `delete_matched` raises
  `RedisClient::CannotConnectError` when Redis is down, no longer `Redis::CannotConnectError`.

## CER1

The first fix replaced the bytes an item had written in the shared buffer. A reviewer showed that better_html, with
filename annotations on, then repeats earlier items, because its templates return the whole buffer as a String. The
second one renders the items into a buffer that is cleared after each item. It gives 8.1's output for every case of
`collections.rb` except blocks with `render layout:, collection:`, which raise on 8.1.

A returned Array is joined as on 8.1; printing it broke the attributes of the tags in it.

Not matched: `return content_for(...)` gives each item its value at that moment, on 8.1 every item gets the last one. A
collection whose `each` rescues errors from its own block keeps the failed item's markup, as on main without the fix.

A public app with the pattern: `_supplementary_document.html.erb` in postcode/senoia returns inside its markup when nobody
is signed in, and two views render it with `collection:`. That is read from its source, not run.

## Not checked

* Counters and cache sequences in Redis: a sample of the differences was inspected, not all of them.
* Migrations on PostgreSQL and MySQL, and removed methods beyond reading their names.
* `ConnectionStub` in Action Cable tests, whose removal is recorded elsewhere.

The full runs are in lowrail-data as `runs-20261230.tar.xz`; `route_helpers_recall` is `route_helpers.rb` with `RECALL=1`.
