---
id: DPR1
repo: drapergem/draper
kind: fix
area: "Decorators as job arguments"
reviewer:
branch: g3-decorators-in-jobs-on-rails-8-2
head: "9f0cc3373eb24537fba7067375dfa1cfe43e089a"
base: master
built_on: "e474a71"
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2cbd1-7f87-7620-9864-7e414210eb3b
evidence: [bench/upstream/ecosystem/patches/g3-draper-decorators-in-jobs.patch]
impact: "draper (65.8M downloads) on Rails main: a job or deliver_later mail that gets a decorator receives the plain record with delegate_all, without an error, and raises DeserializationError with delegate :id. Active Job looks up records with where since rails/rails 57742."
rank:
risky: false
contributing: "CONTRIBUTING: tests, bundle exec rake passes. PR template: description, testing, to-dos, references. No AI policy. CHANGELOG has an Unreleased section whose entries link the PR."
ci: {head: "9f0cc3373eb24537fba7067375dfa1cfe43e089a", ran: ["rake, Ruby 4.1.0, Rails 8-1-stable: only 2 Mongoid examples fail, for lack of a server", "rake on Rails main: 322 examples, 1 failure that main has without the patch (load_strategy_spec stubs a frozen constant)", "spec/dummy decorators, jobs and mailers on both: 43 examples, no failures"], skipped: ["the other Ruby and Rails versions of the CI matrix", "Mongoid: no server"]}
state: ready
pr: 969
note: "2026-12-31, ecosystem round 3. Forked and pushed with Thomas's OK; rerun by the coordinator on Rails main 106590f21c with and without the change. The commit is the git am patch in bench/upstream/ecosystem/patches/g3-draper-decorators-in-jobs.patch. Accepted: on Ruby 2.7 an empty filter hash passed to a delegated where is dropped; a hand-written where(primary_key => [ids]) on a decorator is also decorated."
ownership: {date: 2026-12-31, checked: ["no branch diff (gh api repos/drapergem/draper/compare/master...thomasklemm:g3-decorators-in-jobs)"], hits: []}
passes:
  - {reviewer: thomas, head: "9f0cc3373eb24537fba7067375dfa1cfe43e089a", date: 2026-12-31, verdict: approve, open: "'Ja zu allen drei: SNV1 und AJK2 öffnen, die drei Gems forken'"}
  - {reviewer: astra, orb: "TU-035OErPIHzaXDxSDGhqfcu", head: "dbd4b54d32c8ae8add0bd61789d681e0eb5a897c", date: 2026-12-31, verdict: changes, open: "custom find-only decorators, adopted; block passing and GlobalID below 1.2 declined"}
  - {reviewer: opus, orb: "TU-035OErQrfnLcm5pog551Ah", head: "dbd4b54d32c8ae8add0bd61789d681e0eb5a897c", date: 2026-12-31, verdict: changes, open: "the lookup used the app's collection decorator, fixed"}
  - {reviewer: astra, orb: "TU-035OErPIHzaXDxSDGhqfcu", head: "9f0cc3373eb24537fba7067375dfa1cfe43e089a", date: 2026-12-31, verdict: approve, open: "text nit, adopted in short"}
  - {reviewer: opus, orb: "TU-035OErQrfnLcm5pog551Ah", head: "9f0cc3373eb24537fba7067375dfa1cfe43e089a", date: 2026-12-31, verdict: approve, open: ""}
---

# Keep records decorated in jobs on Rails 8.2

## Description

On Rails main, a job that receives a decorator can get the plain record instead:

```ruby
class ProductDecorator < Draper::Decorator
  delegate_all
end

SomeJob.perform_later(product.decorate)
# perform receives a plain Product
```

With `delegate :id` instead of `delegate_all`, the job raises `ActiveJob::DeserializationError`. Mails sent with `deliver_later` are affected too.

Since rails/rails#57742, Active Job looks up its arguments with `where(primary_key => ids)` instead of `find(id)`, and Draper only decorates the result of `find`. This also decorates the result of that one lookup. With `delegate_all`, other `where` calls on a decorator still go to the model unchanged.

## Testing

1. Point the Gemfile at Rails main.
1. Run the decorator, job and mailer specs in `spec/dummy`. Without the change to `lib`, 5 of them fail.

## To-Dos
- [x] tests
- [x] documentation (the comment in `global_id.rb`)

## References
* rails/rails#57742
