# Support assigning and querying ActiveHash records on Rails 8.2

On Rails main, assigning an ActiveHash record to a polymorphic `belongs_to` raises:

```
NoMethodError: undefined method 'schema_context' for class Country
```

`School.where(city: city)` with `belongs_to_active_hash :city` raises the same error.

Active Record now asks the record's class for `schema_context`, `current_schema_context`, `primary_key_definition` and `resolve_alias` to find the keys of an association. This adds the four methods next to `polymorphic_name` and `composite_primary_key?`, which exist for the same reason. Released Rails versions don't call them.

The existing polymorphic spec fails on Rails main without this change. A new spec covers `where`, which works with these associations since Rails 8.1.
