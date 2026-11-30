# frozen_string_literal: true

# Rackup for cow.rb's Puma: the census boot, then the Rails app.
require_relative "cow_hooks"
CowHooks.boot
run Rails.application
