# On Ruby 4.1.0, export MOBILITY_PATH=/path/to/mobility, then run bundle install && bundle exec ruby probe.rb here.
require "mobility"
raise unless Mobility::Plugin
