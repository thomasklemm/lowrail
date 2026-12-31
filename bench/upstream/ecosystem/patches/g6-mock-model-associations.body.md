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
