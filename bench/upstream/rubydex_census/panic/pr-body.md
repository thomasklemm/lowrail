Title: Detach every reference sharing a name when unresolving dependents

After a namespace is reopened in another document, resolving again adds a constant's references a second time when several references share the same name. Debug builds hit the "Cannot add the same exact reference to a declaration twice" assertion. In release builds the declaration lists the duplicates, gains more with each reopen, and keeps the IDs of references that no longer exist after the referencing document is deleted.

```ruby
graph = Rubydex::Graph.new
graph.index_source("file:///foo.rb", <<~RUBY, "ruby")
  module Foo
    A = 1
    A
    A
  end
RUBY
graph.resolve

graph.index_source("file:///reopen.rb", "module Foo; end\n", "ruby")
graph.resolve
```

`unresolve_dependent_references` detached each reference through `unresolve_reference`, which only removes it from the declaration when it is the one that unresolves the shared name, so only the first reference was removed. This change reads the old declaration once and detaches every reference from it.
