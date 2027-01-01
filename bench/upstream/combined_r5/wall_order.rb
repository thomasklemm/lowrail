# frozen_string_literal: true

# ruby wall_order.rb ROUND APP: the arm order of one app in one round (wall-rule.md).
APPS = %w[blog campfire casa fizzy hackatime lobsters mastodon pingcrm react-starter-kit redprints-cfp rubygems writebook].freeze
round = Integer(ARGV[0])
pair = (round - 1) / 2
first = APPS.shuffle(random: Random.new(20270101 + pair)).first(APPS.size / 2).include?(ARGV.fetch(1))
puts first ^ round.even? ? "w o o2 w2" : "o w w2 o2"
