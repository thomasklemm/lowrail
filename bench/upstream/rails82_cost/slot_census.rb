# frozen_string_literal: true

# cpu_census.rb for a slot: the app copy .corpus/census-SLOT-APP with databases of its own (suffix _SLOT).
#   SLOT=s1 ruby slot_census.rb run ...            as script/cpu-census run
#   SLOT=s1 ruby slot_census.rb bundle APP SPEC    only the Gemfile variant
# TUNABLES is passed to the app as GLIBC_TUNABLES.
slot, tunables = ENV.fetch("SLOT"), ENV["TUNABLES"].to_s # before the census clears the environment
load File.expand_path("../../../script/cpu-census", __dir__)
CpuCensus.send(:remove_const, :HARNESS)
CpuCensus::HARNESS = File.join(__dir__, "cpu_harness.rb")
Census.singleton_class.prepend(Module.new do
  define_method(:env_for) do |*args, **options|
    super(*args, **options).to_h { |k, v| [k, k.end_with?("DATABASE_URL") && v ? "#{v}_#{slot}" : v] }.merge(tunables.empty? ? {} : { "GLIBC_TUNABLES" => tunables })
  end
end)
if ARGV[0] == "bundle"
  puts Census.variant("census-#{slot}", ARGV[1], Census.resolve_rails(ARGV[2]), Census.ruby_bin("4.1.0"))
else
  CpuCensus.main([*ARGV, "--corpus", "census-#{slot}"])
end
