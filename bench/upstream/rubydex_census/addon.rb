# frozen_string_literal: true

# Rails add-on census: like run.rb, but each app is indexed a second time together with the synthetic reference
# documents RubydexRails builds from the first graph. Writes APP.json with the remaining candidates, the removed ones
# and, for each removed one, the add-on rules that name it (or a namespace it is nested in).
#   ruby -I RUBYDEX/lib -I rubydex-rails/lib bench/upstream/rubydex_census/addon.rb OUT_DIR APP_DIR...
# Each app runs in a fork, so inflection rules read from one app do not leak into the next.
require "json"
require "rubydex"
require "rubydex_rails"

out = ARGV.shift
Dir.mkdir(out) unless Dir.exist?(out)
rbs = Gem.path.flat_map { Dir.glob(File.join(_1, "gems", "rbs-[0-9]*/")) }
  .max_by { Gem::Version.new(File.basename(_1).delete_prefix("rbs-")) }

def build(app, paths, documents = {})
  graph = Rubydex::Graph.new
  graph.load_config(Rubydex::Config.load(app))
  graph.index_all(paths)
  documents.each { |uri, source| graph.index_source(uri, source, "ruby") }
  graph.resolve
  graph
end

def candidates(graph, app)
  graph.dead_code_candidates.map do |d|
    locs = d.definitions.map(&:location).map do |l|
      disp = l.to_display
      "#{disp.uri.sub("file://#{app}/", "")}:#{disp.start_line}"
    end.sort
    { name: d.name, kind: d.class.name.split("::").last, locations: locs }
  end.reject { |r| r[:locations].all? { _1.start_with?("file://", "rails-addon://") } }.sort_by { _1[:name] }
end

ARGV.each do |app|
  pid = fork do
    app = File.expand_path(app)
    name = File.basename(app).delete_prefix("rdx-")
    paths = Dir.children(app).map { File.join(app, _1) }
      .select { File.directory?(_1) || Rubydex::Graph::INDEXABLE_EXTENSIONS.include?(File.extname(_1)) }
    paths += Dir.glob(File.join(app, "bin", "*")).select { File.file?(_1) && File.read(_1, 64).to_s.match?(/\A#!.*ruby/) }
    paths += %w[Rakefile Gemfile].map { File.join(app, _1) }.select { File.file?(_1) }
    paths += [File.join(rbs, "core")] if rbs
    t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    base_graph = build(app, paths)
    base = candidates(base_graph, app)
    rules = RubydexRails.entry_points(base_graph, app)
    documents = rules.to_h { |rule, names| ["rails-addon:///#{rule}", names.map { "::#{_1}\n" }.join] }
    head = candidates(build(app, paths, documents), app)
    left = head.map { _1[:name] }.to_set
    removed = base.reject { left.include?(_1[:name]) }.map do |row|
      by = rules.select { |_, names| names.any? { row[:name] == _1 || _1.start_with?("#{row[:name]}::") } }.keys
      row.merge(rules: by)
    end
    File.write(File.join(out, "#{name}.json"), JSON.pretty_generate(
      app: name, source: File.read(File.join(app, ".lowrail-corpus-source")).strip,
      seconds: (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t).round(2),
      base: base.size, remaining: head.size, rules: rules.transform_values(&:size),
      added: head.reject { |r| base.any? { _1[:name] == r[:name] } }, removed: removed, candidates: head))
    puts "#{name}: #{base.size} -> #{head.size} (#{removed.size} removed)"
  end
  Process.wait(pid)
end
