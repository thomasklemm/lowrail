---
id: SNV1
repo: rails/rails
kind: fix
area: "Active Model and Active Record, dup"
reviewer:
branch: dup-nested-values
head: "5b788ca2a5b2d7c08276cb1f916fe4d3e624c365"
base: main
built_on: "94d5c00a16"
introduced_by: 60878
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c800-eee6-7264-8bea-05bdf35b3f0a
evidence: [bench/upstream/siblings_1230]
impact: "Unreleased 8.2 regression since 2026-12-24: after dup of an unsaved record whose JSON, serialized, store or PostgreSQL array attribute was read, the two records share nested values, so changing one silently changes the other and both can be saved with it. 8.1 keeps them apart. Ordinary code: copying an unsaved record built from a template and adjusting its settings. No public app confirmed to hit it."
rank: 1
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor bug fix"
ci: {head: "5b788ca2a5b2d7c08276cb1f916fe4d3e624c365", ran: ["bundle exec rake test in activemodel, Ruby 4.1.0: 1336 runs, 0 failures", "bundle exec rake test:sqlite3_mem in activerecord: 11382 runs, 0 failures, 4 errors because this machine has no sqlite3 command", "the same merged with DCA1: 11384 runs, 0 failures, the same 4 errors", "bundle exec rake test:postgresql in activerecord: 12884 runs, 0 failures, 4 ForeignTableTest errors, the same as on main", "dup_test.rb with the lib of main: the nested values and frozen value tests fail, the record and YAML tests guard rejected versions", "bundle exec rubocop on the changed files"], skipped: ["MySQL", "the other frameworks", "the other Ruby versions of the CI matrix"]}
state: reviewed
pr:
note: "2026-12-31: 60878 and its discussion say nothing about sharing; it wanted dup to keep which attributes were assigned. Five versions: casting again (40b1b6f84d) could raise and converted values twice; deep_dup (8d1c64938d) copied records in the value; tracking every copied object (4586896db8) linked frozen constants; no tracking (0b067de2ea) made YAML with a repeated array look changed; the head tracks unfrozen objects only. The reviewers disagree on the head, so it needs Thomas's OK. Astra's two open cases were reproduced (copied_yaml_default.rb): the untouched copy reports a change and inserts the value explicitly, but the saved value is equal. They need a YAML default that uses the same array as hash key and value, or code that freezes a repeated array after reading it. Astra's remedy adds a YAML capability to the serialized type and copies hash keys; left out as too much code for that. Known limits: a mutable object of another class in a value, such as a Struct, still shares its state with the copy, 8.1 keeps it apart if the type rebuilds it; nested values of untyped attributes are now separate, 8.1 shares them; a mutable array put under two JSON keys stays one array in the copy, as in the original. clone and becomes share on purpose, as on 8.1. Cost: new as on main; dup of an unsaved record 23 objects as on main, 40 on 8.1; a read JSON value adds 6 objects and about 5 us."
ownership: {date: 2026-12-31, checked: ["open PRs cross-referencing #60878","open PRs naming dup_with_nested_values, copy_nested, init_attributes that change activemodel/lib/active_model/attribute.rb, activerecord/lib/active_record/core.rb"], hits: []}
passes:
  - {reviewer: thomas, head: "5b788ca2a5b2d7c08276cb1f916fe4d3e624c365", date: 2026-12-31, verdict: approve, open: "'Ja zu allen drei: SNV1 und AJK2 öffnen, die drei Gems forken'; saw that Astra objects to the YAML default case"}
  - {reviewer: astra, orb: TU-035OEk0jX45vfvg1zqDLPJ, head: "40b1b6f84d0f6483428650fb3389eddf8eb26c51", date: 2026-12-31, verdict: changes, open: "sharing immutable attributes leaks reads and cached values; casting changes values and can raise"}
  - {reviewer: opus, orb: TU-035OEk2qk9By0qH5U6cSU9, head: "40b1b6f84d0f6483428650fb3389eddf8eb26c51", date: 2026-12-31, verdict: changes, open: "accessed_fields of the original change; the speed claim is wrong; dup can raise"}
  - {reviewer: astra, orb: TU-035OEk0jX45vfvg1zqDLPJ, head: "8d1c64938dfa6dfa033ec89d14c3b9eaa868d920", date: 2026-12-31, verdict: changes, open: "deep_dup turns a saved record in the value into a new one and loses Array subclasses"}
  - {reviewer: opus, orb: TU-035OEk2qk9By0qH5U6cSU9, head: "8d1c64938dfa6dfa033ec89d14c3b9eaa868d920", date: 2026-12-31, verdict: changes, open: "same: records in the value lose their id"}
  - {reviewer: astra, orb: TU-035OEk0jX45vfvg1zqDLPJ, head: "4586896db8dd37804b95752ba092569ee6bcc231", date: 2026-12-31, verdict: changes, open: "containers that can't be copied; deep recursion"}
  - {reviewer: opus, orb: TU-035OEk2qk9By0qH5U6cSU9, head: "4586896db8dd37804b95752ba092569ee6bcc231", date: 2026-12-31, verdict: changes, open: "one frozen constant under two keys becomes one shared object, wrong data saved"}
  - {reviewer: astra, orb: TU-035OEk0jX45vfvg1zqDLPJ, head: "0b067de2ea1f45d55c267e729d1461f941a58bc1", date: 2026-12-31, verdict: changes, open: "a YAML default with one array under two keys looks changed in the copy"}
  - {reviewer: opus, orb: TU-035OEk2qk9By0qH5U6cSU9, head: "0b067de2ea1f45d55c267e729d1461f941a58bc1", date: 2026-12-31, verdict: approve, open: "withdrawn later: it missed that false change"}
  - {reviewer: astra, orb: TU-035OEk0jX45vfvg1zqDLPJ, head: "5b788ca2a5b2d7c08276cb1f916fe4d3e624c365", date: 2026-12-31, verdict: changes, open: "a YAML default still looks changed in the copy when it repeats an array as hash key and value, or a repeated array was frozen after reading; wants a YAML-specific rule"}
  - {reviewer: opus, orb: TU-035OEk2qk9By0qH5U6cSU9, head: "5b788ca2a5b2d7c08276cb1f916fe4d3e624c365", date: 2026-12-31, verdict: approve, open: "none; suggests the sentence on repeated values, in the body"}
---

# Copy nested hashes and arrays when duplicating a new record

Changing a nested value in the copy of an unsaved record also changes the original, if the attribute was read before:

```ruby
post = Post.new(settings: { "tags" => ["ruby"] })
post.settings
copy = post.dup
copy.settings["tags"] << "rails"
post.settings # => { "tags" => ["ruby", "rails"] }
```

This affects JSON, serialized, `store` and PostgreSQL array attributes. In Rails 8.1, `dup` assigned every value again, and casting it for these types also copied its contents. Since #60878, new records skip that to keep track of which attributes were assigned, and `Attribute#dup` only makes a shallow copy.

Copy the hashes, arrays and strings in values that were read. Other objects in them are still shared, so that a record in an array stays the same record. A value that appears twice stays one object in the copy, so that YAML with aliases isn't seen as changed.

## For Thomas

What breaks: code builds a new post with a list of tags in its settings, copies it before saving, and adds a tag to the copy. The original gets the tag too. There is no error.

Why: since last week, copying an unsaved record copies the settings but not the lists inside them, so both records use the same list.

What changes: the copy gets its own lists, as in 8.1.

How likely people hit it: apps that copy unsaved records with JSON or serialized settings. Copies of saved records are fine.

Your decision: Opus approves, Astra doesn't. With an unusual YAML default, a copy nobody edited still counts as changed. What gets saved is the same. Fixing that needs a special rule for YAML in Rails, which I left out.
