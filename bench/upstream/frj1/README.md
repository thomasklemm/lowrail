# FRJ1: `from_json` ignores a model's own `attributes=`

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 8ebc9a8b57 (fork branch `from-json-overridden-attributes-writer`), 2026-12-30, Ruby 4.1.0.

**What breaks:** a model includes `ActiveModel::Model` and defines `attributes=`, as the documentation of `from_json` shows. On main `from_json`
doesn't call it. A writer that skips unknown keys then raises `UnknownAttributeError`; one that converts values silently stops converting.

**Cause:** rails/rails 51781 (50e1ff6821) calls `assign_attributes` whenever the model has it, so that an overridden `assign_attributes` is
used. `ActiveModel::Model` always has it. The PR doesn't mention models that override `attributes=`.

**Fix:** call `assign_attributes` only when the model overrides it, and `attributes=` otherwise. A model that overrides both gets
`assign_attributes`, as on main.

**Rejected version:** ba5328085e asked for the owner of `method(:attributes=)`. Both reviewers showed that it raised for a model with a `method`
attribute.

**Reviews of 8ebc9a8b57:** Opus approves. Astra asks for changes, for three models that work on main and raise with the fix: one whose
`respond_to?` announces a dynamic `assign_attributes` that `public_method` can't find, one with an attribute named `public_method`, and one that
undefines `attributes=`. We know no code that does this and kept the one-line condition. All 20 other differences from main in Astra's 108
cases are intended. Neon is out: Gemini allowance used up.

**Who hits it:** [Open OnDemand](https://github.com/OSC/ondemand)'s `BatchConnect::Session` and `SessionContext` have the pattern. `Session.all`
rescues the error and renames the session file to `.bak`. This comes from reading its code; the app is on Rails 7.2 and I didn't run it.

[from_json.rb](from_json.rb) compares 20 writer combinations ([outputs](runs)). All Active Model tests pass: 1,337 runs, 0 failures.
