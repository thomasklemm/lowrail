# frozen_string_literal: true

# Dead-constant census: index each census app's source (plus core RBS and its bin/ scripts) with a rubydex
# checkout's native extension and write every dead_code_candidates entry with its definition locations.
#   ruby -I RUBYDEX/lib bench/upstream/rubydex_census/run.rb OUT_DIR APP_DIR...
# Apps are source-only (no bundle installed): gem code is not indexed, so only references from the app itself count.
require "json"
require "rubydex"

out = ARGV.shift
Dir.mkdir(out) unless Dir.exist?(out)
rbs = Gem.path.flat_map { Dir.glob(File.join(_1, "gems", "rbs-[0-9]*/")) }
  .max_by { Gem::Version.new(File.basename(_1).delete_prefix("rbs-")) }

ARGV.each do |app|
  app = File.expand_path(app)
  name = File.basename(app).delete_prefix("rdx-")
  graph = Rubydex::Graph.new
  graph.load_config(Rubydex::Config.load(app))
  paths = Dir.children(app).map { File.join(app, _1) }
    .select { File.directory?(_1) || Rubydex::Graph::INDEXABLE_EXTENSIONS.include?(File.extname(_1)) }
  scripts = Dir.glob(File.join(app, "bin", "*")).select { File.file?(_1) && File.read(_1, 64).to_s.match?(/\A#!.*ruby/) }
  scripts += %w[Rakefile Gemfile].map { File.join(app, _1) }.select { File.file?(_1) }
  paths += scripts
  paths += [File.join(rbs, "core")] if rbs
  t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  errors = graph.index_all(paths)
  graph.resolve
  rows = graph.dead_code_candidates.map do |d|
    locs = d.definitions.map(&:location).map do |l|
      disp = l.to_display
      "#{disp.uri.sub("file://#{app}/", "")}:#{disp.start_line}"
    end.sort
    { name: d.name, kind: d.class.name.split("::").last, locations: locs }
  end.reject { |r| r[:locations].all? { _1.start_with?("file://") } }.sort_by { _1[:name] }
  File.write(File.join(out, "#{name}.json"), JSON.pretty_generate(
    app: name, source: File.read(File.join(app, ".lowrail-corpus-source")).strip, files: graph.documents.count,
    scripts: scripts.map { _1.delete_prefix("#{app}/") }, index_errors: errors.size,
    seconds: (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t).round(2), candidates: rows))
  puts "#{name}: #{graph.documents.count} files, #{rows.size} candidates"
end
