# Attach to notifications on Rails 8.2

An app with logstasher enabled doesn't boot on Rails main:

```
NoMethodError: undefined method 'attach_to' for class LogStasher::ActionView::LogSubscriber
```

Rails' own log subscribers now read structured events (rails/rails#55900), so their subclasses can't be attached to notifications any more. Rails still sends the notifications.

On Rails 8.2, the view and job subscribers now inherit from `ActiveSupport::LogSubscriber`, with the log levels they had. `suppress_app_log` also removes Rails' loaded subscribers from the event reporter. Released versions keep the current parent classes.

For a page view and a job, 8.1 and main write the same logstash lines at the warn, info and debug levels.

`record_enabled` is not covered: it already fails since Rails 7.2, which removed `runtime`.
