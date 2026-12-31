---
id: RMM1
repo: rspec/rspec-activemodel-mocks
kind: fix
area: "mock_model in belongs_to on Rails 8.2"
reviewer: JonRowe
branch: g6-mock-model-rails-8-2
head: "ad6636ffccbd4812bd2146c4da63c0687b2a279b"
base: main
built_on: "f38341175e954a2d78455f8040cc172dfeb00d3b"
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/ecosystem/patches/g6-mock-model-associations.patch, bench/upstream/ecosystem/mock-model]
impact: "rspec-activemodel-mocks (27.1M downloads) on Rails main: assigning mock_model(\"Name\") to a belongs_to raises NoMethodError: schema_context, and where with a mock of a real model raises for read_attr. Assigning mocks of real models works."
rank:
risky: false
contributing: "no CONTRIBUTING, no PR template, no AI policy in the repository; the RSpec code of conduct asks to credit LLM use"
ci: {head: "ad6636ffccbd4812bd2146c4da63c0687b2a279b", ran: ["rspec spec, Ruby 4.1.0, two seeds: 110 examples, no failures on Rails 8-1-stable and on main; main has 2 failures in the existing 108 without the patch", "rspec on the latest Rails 4.0 to 7.2 of each minor on head 8d850486, which differs by one spec condition, and Rails 3.2 with the final spec file: no failures"], skipped: ["cucumber features", "the other Ruby and Rails versions of the CI matrix"]}
state: held
pr:
note: "2026-12-31, ecosystem round 3. Not pushed: thomasklemm has no fork of the gem. The commit is the git am patch in bench/upstream/ecosystem/patches/g6-mock-model-associations.patch. Left out: where on a composite-key association with a named mock works on 8.1 and still raises on main; it needs is_a?(ActiveRecord::Base) on the stand-in (belongs_to :custom, class_name: \"Maker\", foreign_key: [:zone, :code], primary_key: [:zone, :code]; m = mock_model(\"Maker\", zone: 1, code: 2); Car.where(custom: m)). Also left out: schema_loaded?, which only the experimental make_reflections_shareable! asks for."
ownership: {date: 2026-12-31, checked: ["open issues and PRs of the gem, none about Rails 8.2"], hits: []}
passes:
  - {reviewer: astra, orb: "TU-035OHG1e46eeXQ7YB7DpwP", head: "5c02c28e3f84e44daf6bde3092ac463c4abb9913", date: 2026-12-31, verdict: changes, open: "read_attr missing, adopted; composite-key where left out"}
  - {reviewer: opus, orb: "TU-035OHG6f7fcLCANPYBbEdm", head: "5c02c28e3f84e44daf6bde3092ac463c4abb9913", date: 2026-12-31, verdict: changes, open: "stale keys from a shared schema context, adopted; text narrowed"}
  - {reviewer: astra, orb: "TU-035OHG1e46eeXQ7YB7DpwP", head: "8d850486643c2f49cdc19faffab82411b210a969", date: 2026-12-31, verdict: nits, open: "schema_loaded? for Ractor preparation, left out"}
  - {reviewer: opus, orb: "TU-035OHG6f7fcLCANPYBbEdm", head: "8d850486643c2f49cdc19faffab82411b210a969", date: 2026-12-31, verdict: changes, open: "where spec fails on Rails 3.2, condition adopted"}
  - {reviewer: astra, orb: "TU-035OHG1e46eeXQ7YB7DpwP", head: "ad6636ffccbd4812bd2146c4da63c0687b2a279b", date: 2026-12-31, verdict: approve, open: ""}
  - {reviewer: opus, orb: "TU-035OHG6f7fcLCANPYBbEdm", head: "ad6636ffccbd4812bd2146c4da63c0687b2a279b", date: 2026-12-31, verdict: approve, open: ""}
---

# Support `mock_model` in `belongs_to` on Rails 8.2

On Rails main, two uses of `mock_model` with a `belongs_to` association raise:

```ruby
car.maker = mock_model("Maker") # a class that doesn't exist
# => NoMethodError: undefined method 'schema_context' for class Maker

Car.where(maker: mock_model(Maker)) # a real model
# => received unexpected message :read_attr with ("id")
```

To find the keys of an association, Active Record now asks the class for `schema_context`, `current_schema_context`, `primary_key_definition` and `resolve_alias`, and the record for `read_attr`. This adds them next to the methods earlier Rails versions needed.

The two existing specs in "as association that doesn't exist yet" fail on Rails main without this change.

## For Thomas

What breaks: specs can use a stand-in for a model, such as `mock_model("Maker")`. On Rails main a stand-in built from a name can't be assigned to a `belongs_to`, and none can be used in a query.

What changes: the stand-in answers five more questions that Rails now asks about a model.

Why it is safe: released Rails versions never ask them.
