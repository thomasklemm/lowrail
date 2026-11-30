# frozen_string_literal: true

# Counts dead-code candidates that are namespaces with at least one non-candidate member below them.
#   ruby -I RUBYDEX/lib namespaces.rb APP_DIR...
require "rubydex"
rbs = Gem.path.flat_map { Dir.glob(File.join(_1, "gems", "rbs-[0-9]*/")) }.max_by { Gem::Version.new(File.basename(_1).delete_prefix("rbs-")) }
tot = [0, 0]
ARGV.each do |app|
  g = Rubydex::Graph.new
  g.load_config(Rubydex::Config.load(app))
  paths = Dir.children(app).map { File.join(app, _1) }.select { File.directory?(_1) || Rubydex::Graph::INDEXABLE_EXTENSIONS.include?(File.extname(_1)) }
  paths << File.join(rbs, "core")
  g.index_all(paths); g.resolve
  cands = g.dead_code_candidates.reject { |d| d.definitions.all? { _1.location.to_display.uri.include?("/gems/rbs-") } }
  dead = cands.map(&:name).to_h { [_1, true] }
  live = g.declarations.map(&:name).reject { dead[_1] || _1.include?("#") || _1.include?("<") }
  ns = cands.map(&:name).select { |n| prefix = "#{n}::"; live.any? { _1.start_with?(prefix) } }
  tot[0] += cands.size; tot[1] += ns.size
  puts "#{File.basename(app)}: #{cands.size} candidates, #{ns.size} namespaces with live members  e.g. #{ns.first(3).join(", ")}"
end
puts "total: #{tot[0]} candidates, #{tot[1]} namespaces with live members"
