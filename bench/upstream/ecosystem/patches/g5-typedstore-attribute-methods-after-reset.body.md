# Define the store's attribute methods again on Rails 8.2

On Rails main, `public?` and the other generated store methods disappear after `reset_column_information`:

```ruby
class Shop < ActiveRecord::Base
  typed_store(:settings) { |s| s.boolean :public, default: false }
end

Shop.new.public? # => false
Shop.reset_column_information
Shop.new.public? # => NoMethodError
```

Rails no longer calls `undefine_attribute_methods` there. It drops the generated methods when it next generates them, since rails/rails#61271, so the gem didn't notice that its own were gone.

This defines them whenever Rails has generated the model's methods. Released Rails versions behave as before.
