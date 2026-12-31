---
id: AJK2
repo: rails/rails
kind: fix
area: "Active Job, argument serialization"
reviewer: amatsuda
branch: ajk2-serialize-flagged-keywords
head: "239091742524ab3c5c8a315106ccdf3bc695741c"
base: main
built_on: "7b6b171f6fdbbd2d8f431b5f6cc4da76150fc9e0"
introduced_by: 60468
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/ajk2]
impact: "Unreleased 8.2 regression since 2026-12-18: ActiveJob::Arguments.serialize turns the keyword arguments of a ruby2_keywords method into a positional Hash. In ViewComponent's render_later (4.25.0, 69.6M downloads) a component or slot call with keyword arguments then gets them as a positional Hash, and usually raises ArgumentError in the job. 61168 restored only the arguments that Active Job hands out."
rank: 2
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "239091742524ab3c5c8a315106ccdf3bc695741c", ran: ["bundle exec rake test:test test:inline test:async in activejob, Ruby 4.1.0: 576, 264 and 287 runs, no failures", "bundle exec rubocop on the changed files"], skipped: ["the queue adapters that need a service: no Redis, RabbitMQ or PostgreSQL run of the integration tests", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-31: found by view_component 4.25.0 in the ecosystem round 3. Same area as AJK1."
ownership: {date: 2026-12-31, checked: ["open PRs cross-referencing #60468","open PRs naming self, serialize_argument that change activejob/lib/active_job/arguments.rb"], hits: ["references #60468: rails/solid_queue#850 (PR, open, kylekeesling): Pass keyword arguments to concurrency keys on Rails main","references #60468: rubygems/rubygems.org#7179 (PR, open, thomasklemm): Don't check for the Ruby 2 keywords flag in NotifyWebHookJob","names self, changes its file (118 open PRs name it): rails/rails#56728 (PR, open, Saidbek): Add config.active_job.immutable_arguments so perform-argument mutations no longer leak into retries","names self, changes its file (118 open PRs name it): rails/rails#50341 (PR, open, seanpdoyle): Introduce `ActiveJob::Base.locator_options`"]}
passes:
  - {reviewer: thomas, head: "239091742524ab3c5c8a315106ccdf3bc695741c", date: 2026-12-31, verdict: approve, open: "'Ja zu allen drei: SNV1 und AJK2 öffnen, die drei Gems forken'"}
  - {reviewer: astra, orb: "TU-035ODxS1MXTHlDKXhs9gG1", head: "ad482c17d7", date: 2026-12-31, verdict: changes, open: "example, test skip and text; library code unchanged since"}
  - {reviewer: opus, orb: "TU-035ODxUNI3LBGS4epFD3vx", head: "ad482c17d7", date: 2026-12-31, verdict: changes, open: "same points, adopted on 2390917425"}
  - {reviewer: astra, orb: "TU-035ODxS1MXTHlDKXhs9gG1", head: "239091742524ab3c5c8a315106ccdf3bc695741c", date: 2026-12-31, verdict: approve, open: "'can raise' instead of 'raises' in the text, adopted in the body only"}
  - {reviewer: opus, orb: "TU-035ODxUNI3LBGS4epFD3vx", head: "239091742524ab3c5c8a315106ccdf3bc695741c", date: 2026-12-31, verdict: approve, open: ""}
---

# Serialize a hash flagged by `ruby2_keywords` as keyword arguments again

On main, `ActiveJob::Arguments.serialize` turns keyword arguments collected by a `ruby2_keywords` method into a positional hash, because #60468 recognizes keyword arguments only by their type:

```ruby
ruby2_keywords def collect(*args) = args
def render(title, size:) = "#{title} #{size}"

args = ActiveJob::Arguments.serialize(collect("Hi", size: 2))
render(*ActiveJob::Arguments.deserialize(args))
# ArgumentError: wrong number of arguments (given 2, expected 1; required keyword: size)
```

[ViewComponent's `render_later`](https://github.com/ViewComponent/view_component/blob/2ebe9f9e3b6550c9df4d92a847b0acf160617fd2/lib/view_component/serializable/proxy.rb#L73) serializes its arguments this way, so a job that renders a component with keyword arguments can raise.

#61168 restored the flag on the arguments that Active Job returns, but Active Job still recognizes keyword arguments by type alone. This also honors the flag on the arguments it serializes, while Ruby still sets it. They are serialized as in 8.1.

## For Thomas

What breaks: when ViewComponent renders a component in a background job on Rails main, its named arguments arrive as one extra ordinary argument, so the job fails with "wrong number of arguments". Rails 8.1 is fine.

What changes: when Active Job saves a job's arguments, it again recognises named arguments that a library collected the older Ruby way, as 8.1 does.

Why it is safe: ordinary named arguments and ordinary hashes are saved exactly as before.

The open question: in #61168 the author wrote that Active Job itself no longer depends on the old Ruby flag. This makes it depend on the flag again when saving, until Ruby 4.4. ViewComponent has to change by then anyway; without this, its current release breaks on Rails 8.2.
