# frozen_string_literal: true

# The running JIT's counters that name an invalidation, an exit, a compilation or a patch point.
def counters
  if defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?
    stats = RubyVM::YJIT.runtime_stats
    stats.slice(:invalidation_count, :code_region_size, :compiled_iseq_count)
  elsif defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
    (RubyVM::ZJIT.stats || {}).select { |k, v| v.is_a?(Integer) && k.to_s.match?(/invalid|exit|compil|patch|code_region|recompil/) }
  else
    {}
  end
end
