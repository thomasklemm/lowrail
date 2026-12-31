# Keep records decorated in jobs on Rails 8.2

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
