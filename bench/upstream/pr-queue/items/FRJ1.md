---
id: FRJ1
repo: rails/rails
kind: fix
area: "Active Model, from_json"
reviewer:
branch: from-json-overridden-attributes-writer
head: "4caf4f892a19cd520f9c7f7e649aaad8a31f305d"
base: main
built_on: "8fee28d687"
introduced_by: 51781
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/frj1]
impact: "Unreleased 8.2 regression: from_json no longer calls a model's own attributes=, so a writer that skips unknown keys raises UnknownAttributeError. Open OnDemand's BatchConnect::Session has the pattern; its code was read, the app was not run."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "4caf4f892a19cd520f9c7f7e649aaad8a31f305d", ran: ["bundle exec rake test in activemodel, Ruby 4.1.0: 1338 runs, 0 failures", "the new test errors with the old condition", "bundle exec rubocop on the changed files"], skipped: ["the Active Record suite", "the other Ruby versions of the CI matrix"]}
state: merged
pr: 61239
note: "2027-01-01 17:37 UTC: kamipo squashed our two commits into c399288d82; the PR's files are identical to our 4caf4f892a. 2027-01-01: kamipo asked to check attributes= instead of assign_attributes, so that a model overriding both gets its attributes= called as on 8.1; done as he wrote it, with his test. Left as is: a private or protected attributes= without assign_attributes works on 8.1 and main and now raises NoMethodError, and so does an attribute named public_method with ArgumentError; no known code does either. 2026-12-30, evening: Thomas wants wrong behaviour fixed even without a known public app, if private apps can plausibly hit it. Recommended to open: a writer that converts values is silently skipped, reproduced with cents stored as the String 12 on main and the Integer 12 on 8.1 and with the fix. Waits for his OK. 2026-12-30, checked by the coordinator: recommended to stay held. The new test fails without the fix, but the one app found, Open OnDemand, is on Rails 7.2 and raises only when a stored session has a key its class does not know. Open it if an app reports the error. 2026-12-30: held for Thomas to decide on opening. The reviewers disagree: Opus approves, Astra asks for changes for three unusual models that raise with the fix and work on main (see the evidence); no known code does this. No Neon review, because the Gemini allowance is used up. PR 51282 edits the same method."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #51781","open PRs naming from_json that change activemodel/lib/active_model/serializers/json.rb"], hits: ["names from_json, changes its file (1 open PRs name it): rails/rails#51282 (PR, open, seanpdoyle): Transform attributes during `ActiveModel::Serialization::JSON#from_json`"]}
passes:
  - {reviewer: thomas, head: "4caf4f892a19cd520f9c7f7e649aaad8a31f305d", date: 2027-01-01, verdict: approve, open: "standing approval: the coordinator carries out a maintainer's request on our open PR once Astra and Opus approve"}
  - {reviewer: astra, orb: TU-035Oucen8DGjOsSYg5HjXP, head: "4caf4f892a19cd520f9c7f7e649aaad8a31f305d", date: 2027-01-01, verdict: approve, open: "code, body, commit message and reply; its two wording points are in the posted body"}
  - {reviewer: opus, orb: TU-035OueJH4zpsqo6DmgX2va, head: "4caf4f892a19cd520f9c7f7e649aaad8a31f305d", date: 2027-01-01, verdict: approve, open: "code, body and commit message; asked to cut the reply to one line, done"}
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "ba5328085e", date: 2026-12-30, verdict: changes, open: "raised for a model with a method attribute; an inherited alias hid an overridden assign_attributes; reproduced, fixed in the next head"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "ba5328085e", date: 2026-12-30, verdict: changes, open: "raised for a model with a method attribute"}
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "8ebc9a8b5771ce0ebe44a84684936bea4daa0354", date: 2026-12-30, verdict: changes, open: "raises for a dynamic assign_attributes that public_method can't find, for an attribute named public_method, and for a model that undefines attributes=; not changed, see the note"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "8ebc9a8b5771ce0ebe44a84684936bea4daa0354", date: 2026-12-30, verdict: approve, open: "no blockers; knows the public_method attribute case and wouldn't guard against it"}
  - {reviewer: thomas, head: "8ebc9a8b5771ce0ebe44a84684936bea4daa0354", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation, and that astra still objects over three unusual models; asked to open it"}
---

# Call an overridden `attributes=` in `from_json`

Since #51781, `from_json` calls `assign_attributes` when the model has it, so that an overridden `assign_attributes` is used. A model that includes `ActiveModel::Model` and overrides `attributes=` has both, and its `attributes=` was no longer called:

```ruby
class Person
  include ActiveModel::Model
  include ActiveModel::Serializers::JSON
  attr_accessor :name

  def attributes=(hash)
    self.name = hash["name"]
  end
end

Person.new.from_json('{"name":"Bob","age":22}')
# ActiveModel::UnknownAttributeError: unknown attribute 'age' for Person.
```

Call the model's own public `attributes=` if it has one, as 8.1 does, and `assign_attributes` otherwise, so that an overridden `assign_attributes` is still used.

## For Thomas

What breaks: some classes load themselves from JSON and decide in their own method which values to take, for example to ignore keys they don't know. On main that method is skipped, and an unknown key raises an error.

Why: Rails now prefers another method that does the same job. Classes built the usual way always have that method, so their own one is never reached.

What changes: Rails calls the class's own method again if it has one. Otherwise it uses the newer method.

How likely people hit it: Open OnDemand, a portal for supercomputers, stores its sessions this way. If a file fails to load, it renames the file. I read its code and didn't run it. The two reviewers disagree about three unusual classes that this fix would break; I found no real code like that.
