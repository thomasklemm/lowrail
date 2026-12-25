# frozen_string_literal: true

# Puma config for TD1: TD1_THREADS threads, TD1_WORKERS workers (0: single mode).
threads_count = Integer(ENV.fetch("TD1_THREADS", "1"))
threads threads_count, threads_count
workers Integer(ENV.fetch("TD1_WORKERS", "0"))
preload_app! if Integer(ENV.fetch("TD1_WORKERS", "0")) > 0
bind "tcp://127.0.0.1:#{ENV.fetch("TD1_PORT", "3900")}"
environment "production"
rackup File.expand_path("td1.ru", __dir__)
