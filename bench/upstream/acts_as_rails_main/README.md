# AAA1: active_record-acts_as on Rails main

Base `975b4768ae` (master), head `5b799c0a6d` ([patch](fix.patch)), Rails main `789de24219`.

* Base on Rails main: the specs don't load (`stringify_keys` for an Array). Head: 98 examples, 1 failure.
* That failure, `actable_spec.rb:50`, is on base too with Rails 8.0 and 8.1. It follows the Ruby version: the spec
  expects `for #<Pen`, and Ruby 3.3 and later say `for an instance of Pen`. Left alone here.
* [Base](suite-base.txt) and [head](suite-head.txt) agree on Rails 6.0 to 8.1. Gemfiles are our own
  ([acts_matrix.sh](acts_matrix.sh)): the repository's don't install on Ruby 2.7 today (ffi needs a newer Ruby).
* The issue's fix alone isn't enough, and its `reflect_on_association` suggestion is wrong. Each has a spec that fails
  without its part:
  * Rails main passes `_where!` a list of columns as a key for an eager load with a limit. The override turned it into
    the string `["id"]`.
  * Rails main passes it a frozen hash when it preloads a polymorphic association, and the override deletes from it.
  * `reflect_on_association` caches the reflections before the supermodel's are merged in, so a model such as
    `IsolatedPen` loses `:buyers`, on released Rails too. The suite didn't notice. `_reflect_on_association` doesn't.
* [Probe](acts_probe.rb), [base against head](probe-released-diff.txt) on Rails 6.0 to 8.1: only frozen conditions
  differ, which raised `FrozenError` and now work. On main, conditions on several of the model's own columns work too,
  also next to an attribute of the supermodel. They raise on released versions, as before.
* Earlier heads got keys with several columns wrong: `8bd8638082` made `where([:id, :color] => [])`
  [raise](acts_empty.rb) on 7.1 to 8.1, `419180dd2a` stopped routing the other keys next to one on main
  ([acts_second.rb](acts_second.rb)), `7da1b78842` turned a Hash subclass into a plain Hash there
  ([acts_extract.rb](acts_extract.rb)), and `b7f3c0c58b` still went wrong for some Hash subclasses, because `dup` and
  `extract!` depend on what the subclass does ([acts_subclass.rb](acts_subclass.rb)). [acts_findings.rb](acts_findings.rb) has the cases from the first review.
* Accepted: with contradictory conditions such as `[:id, :color] => [[1, "red"]], color: "blue"`, `new` takes its
  defaults from the several-column condition on main. It raised on 8.1. A library that defines `_where!` on a released
  Rails before the gem loads would bypass the override; a code search found none.
* Left open on main ([acts_final.rb](acts_final.rb)): several columns inside a hash under the string table name,
  `where("pens" => { [:id, :color] => ... })`, still raise, as on 8.1, while plain Active Record accepts them. Taking
  the Array keys out after the table-name merge would fix it. A Hash subclass whose `initialize_clone` takes one
  argument raises `ArgumentError` there; it works on 8.1.
* Not part of this change, on base too: `.actables` ignores a custom `as:` (`no such column: ....actable_id`), and the
  README's `require "rspec/acts_as_matchers"` raises `LoadError` in its prose, while its example is right.
