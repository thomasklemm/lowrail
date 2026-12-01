# OO1: reply to the first review comment (2026-12-01)

fatkodima asked that `_get` not be a public name without `:nodoc:` and whether the measured page runs SQL. Head
`96de9f78d3` (parent `eeab6b0037`) replaces `58d25339e4`: the alias line is `alias_method :_get, :[] # :nodoc:` and
the commit message ([msg.txt](msg.txt)) gains "_get is marked :nodoc:, so the API docs no longer list it." The posted
reply is [reply.md](reply.md).

## RDoc

[rdoc_check.sh](rdoc_check.sh) runs Rails' API generator (railties `rails/api/generator`, sdoc 2.6.5, rdoc 6.15.0,
`-f api -T rails --markup=markdown -e UTF-8`, bundle [Gemfile.rdoc](Gemfile.rdoc)) on `ordered_options.rb` with one
alias line per variant; each `rdoc-*/` keeps the input file, the generated `OrderedOptions.html` and the log.

| Alias line | keywords | `_get` anchors | `[]` documented |
| --- | --- | ---: | --- |
| `# preserve the original #[] method` (old) | `[]=, [], _get, dig, …` | 4 | yes, "Also aliased as: _get" |
| `# :nodoc:` (pushed) | `[]=, [], dig, …` | 0 | yes |
| `# :nodoc: preserve the original #[] method` | `[]=, [], dig, …` | 0 | yes |

The old build matches api.rubyonrails.org (v8.1.4.1, fetched 2026-12-01, [api-OrderedOptions.html](api-OrderedOptions.html)),
which lists `_get` under "Instance Public methods"; edgeapi does too ([edge-OrderedOptions.html](edge-OrderedOptions.html)).
`ordered_options_test` 35 runs and `configurable_test` 10 runs green on the new head (Ruby 4.0.9, [Gemfile.astest](Gemfile.astest)).

## SQL in writebook `GET book`

`script/census setup --corpus census-oo1sql --rails …@eeab6b0037 --ruby 4.0.9 --apps writebook`, then
[sql_count.rb](sql_count.rb) with `CENSUS_LOGGING=generated`, Redis db 0 flushed and the setup's database restored
before boot ([sql-base.json](sql-base.json), statements included). Ruby 4.0.9, not v3's 4.0.10; the SQL doesn't depend
on it. The request goes through `Rails.application` via the harness's Rack::Test client.

* Cold (first request on an empty cache): 15 SQLite queries, 27 query cache hits, 5 fragment misses written.
* Warm (after 101 requests, as v3 measured): 8 SQLite queries (accounts, sessions, users, books joined with
  accesses, active_storage_attachments, leaves, sections, accesses), 3 query cache hits and one Redis fragment hit,
  the same on every request. `sql_shape` 11.0 per op (it counts cache hits), digest `5700cd013f909aa6`.

Writebook's production logging is the generated template's in effect (tagged STDOUT logger, `request_id` tags,
`RAILS_LOG_LEVEL` default info). SQLite runs in the Ruby process, so v3's Callgrind windows include it; the Redis
server's side of the fragment read is not counted.
