# frozen_string_literal: true

# script/cpu-census with this directory's harness (ruby cpu_census.rb run ...).
load File.expand_path("../../../script/cpu-census", __dir__)
CpuCensus.send(:remove_const, :HARNESS)
CpuCensus::HARNESS = File.join(__dir__, "cpu_harness.rb")
CpuCensus.main(ARGV.dup)
