# frozen_string_literal: true

# Puma configuration for cow.rb: cluster mode, preload_app!, Rails' default 3
# threads, census rackup.
require_relative "cow_hooks"
workers Integer(ENV.fetch("COW_WORKERS", "4"))
threads 3, 3
preload_app!
bind "tcp://127.0.0.1:#{ENV.fetch("COW_PORT")}"
rackup File.join(__dir__, "cow.ru")
environment "production"
worker_timeout 600
worker_boot_timeout 600
before_fork { CowHooks.before_fork }
if respond_to?(:before_worker_boot)
  before_worker_boot { CowHooks.worker_boot }
else
  on_worker_boot { CowHooks.worker_boot }
end
