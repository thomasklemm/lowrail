# frozen_string_literal: true

require_relative "../census8/cpu_harness"

app, output, variant = ARGV
RailsCensus.boot(app)
load File.join(ENV.fetch("ACP_#{variant.delete_suffix('2').upcase}"), "activerecord/lib/arel/collectors/composite.rb")
RailsCensus.cpu_profile(app, output)
