# frozen_string_literal: true

# The call paths into one frame of a TD1 Vernier profile, inside requests: the
# DEPTH frames above it, with their share of request time.
#
#   ruby vernier_callers.rb PROFILE.json FRAME_NAME [--depth 4] [--top 12]
require_relative "vernier_profile"

path, target = ARGV.fetch(0), ARGV.fetch(1)
depth = (ARGV.index("--depth") && ARGV[ARGV.index("--depth") + 1] || "4").to_i
top = (ARGV.index("--top") && ARGV[ARGV.index("--top") + 1] || "12").to_i
prof = VernierProfile.new(path)
total = 0
paths = Hash.new(0)
prof.threads.each do |th|
  middleware = th.func_name.each_index.select { th.func_name[_1] == "TD1::Middleware#call" }
  th.stacks.each_with_index do |sk, i|
    next unless sk
    fr = th.frames_of.(sk)
    next unless fr.any? { middleware.include?(_1) }
    total += th.weights[i]
    at = fr.index { th.func_name[_1] == target }
    next unless at
    paths[fr[at + 1, depth].map { "#{th.func_name[_1]} (#{VernierProfile.owner(th.func_file[_1])})" }.join(" <- ")] += th.weights[i]
  end
end
sum = paths.values.sum
printf("%s: %.2f%% of request time\n", target, 100.0 * sum / total)
paths.sort_by { -_2 }.first(top).each { |pth, w| printf("  %5.2f%%  %s\n", 100.0 * w / total, pth) }
