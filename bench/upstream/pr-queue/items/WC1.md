---
id: WC1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Record, Associations / WhereClause
reviewer: "byroot / rafaelfranca"
branch: thomasklemm/where-clause-references-other-tables
head: "5fc380a3dc343b61b36473f0313b67e9bce8f2ca"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Adds WhereClause#references_other_tables?(table) so JoinAssociation#join_constraints and AssociationScope#references_other_tables? check predicates without allocating two arrays and two WhereClause instances on every association join whose scope only references its own table. Allocated objects (Ruby 4.1.0dev ZJIT): joins(:wc1_author).to_sql 102 -> 94 (-8 objs, -7.8%), joins(:wc1_author, :wc1_comments).to_sql 152 -> 136 (-16 objs, -10.5%), left_joins(:wc1_author, :wc1_comments).to_sql 150 -> 134 (-16 objs, -10.7%), eager_load(:wc1_author, :wc1_comments).to_a 456 -> 440 (-16 objs). ZJIT wall time (-2.0% to -4.8%) is within noise."
evidence: [bench/upstream/wc1/2026-12-20/wall-zjit]
rank:
risky: false
pr: 60796
state: ready
note: "2026-12-20: 12 lib lines across where_clause.rb, association_scope.rb, join_association.rb + unit test in where_clause_test.rb. Tests: where_clause_test.rb (27 runs, 51 assertions) + relations_test.rb + join_model_test.rb + inner_join_association_test.rb + eager_test.rb (734 runs, 2625 assertions), 0F/0E. Approved by independent adversarial review."
ownership: {date: 2026-12-20, checked: ["open PRs naming references_other_tables?, join_constraints, partition_by_table, predicate_references_other_table? that change activerecord/lib/active_record/associations/association_scope.rb, activerecord/lib/active_record/associations/join_dependency/join_association.rb, activerecord/lib/active_record/relation/where_clause.rb"], hits: ["names join_constraints, changes its file (3 open PRs name it): rails/rails#60425 (PR, open, gmcgibbon): Bind has_many :through join-table scopes to the aliased join table","names join_constraints, changes its file (3 open PRs name it): rails/rails#55358 (PR, open, endenis): [Fix #55177] Put conditions into where clause instead of join constraints","names join_constraints, changes its file (3 open PRs name it): rails/rails#60605 (PR, open, kamipo): Apply an association scope's `limit`/`offset` per record in `preload` and `eager_load`"]}
passes:
  - {reviewer: thermos, head: "5fc380a3dc343b61b36473f0313b67e9bce8f2ca", date: 2026-12-20, verdict: approve, open: "verified predicate equivalence, EMPTY immutability across all callers, join_constraints scope lifecycle, and unit tests"}
  - {reviewer: thomas, head: "5fc380a3dc343b61b36473f0313b67e9bce8f2ca", date: 2026-12-21, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-21"}
---

# Avoid allocating partitioned `WhereClause`s when no other tables are referenced

`JoinAssociation#join_constraints` and `AssociationScope#references_other_tables?` call `WhereClause#partition_by_table` on every association join, even when the scope's `where_clause` is empty or only references the association's own table. Each call allocates two arrays and two `WhereClause` instances.

This adds `WhereClause#references_other_tables?(table)` to check predicates without allocating and only partitions when another table is actually referenced, saving 8 allocations per joined association.

Allocated objects per call (Ruby 4.1.0dev `7bc5bc38c7`, ZJIT):

| | Before | After | Change |
| --- | ---: | ---: | ---: |
| `joins(:author).to_sql` | 102 | 94 | −8 (−7.8%) |
| `joins(:author, :comments).to_sql` | 152 | 136 | −16 (−10.5%) |
| `left_joins(:author, :comments).to_sql` | 150 | 134 | −16 (−10.7%) |
| `eager_load(:author, :comments).to_a` | 456 | 440 | −16 (−3.5%) |
