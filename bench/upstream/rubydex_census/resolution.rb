# frozen_string_literal: true

# Resolution and performance census: for each census app, index (app + core RBS, plus locked gems with GEMS=DIR),
# resolve, and record timings, peak RSS, counts, and every unresolved constant reference made from app code.
#   ruby -I RUBYDEX/lib bench/upstream/rubydex_census/resolution.rb OUT_DIR APP_DIR...
# Each app runs in a fork, so RSS is per app.
require "json"
require "rubydex"

out = ARGV.shift
Dir.mkdir(out) unless Dir.exist?(out)
rbs = Gem.path.flat_map { Dir.glob(File.join(_1, "gems", "rbs-[0-9]*/")) }
  .max_by { Gem::Version.new(File.basename(_1).delete_prefix("rbs-")) }

def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
def rss_kb = File.read("/proc/self/status")[/VmHWM:\s+(\d+)/, 1].to_i

ARGV.each do |app|
  pid = fork do
    app = File.expand_path(app)
    name = File.basename(app).delete_prefix("rdx-")
    paths = Dir.children(app).map { File.join(app, _1) }
      .select { File.directory?(_1) || Rubydex::Graph::INDEXABLE_EXTENSIONS.include?(File.extname(_1)) }
    paths += [File.join(rbs, "core")] if rbs
    gems = 0
    if ENV["GEMS"] && File.file?(lock = File.join(app, "Gemfile.lock"))
      locked = File.read(lock).scan(/^GEM\n(.*?)\n\n/m).join.scan(/^    ([\w.-]+) \(([^)]+)\)$/)
      gem_paths = locked.map { |n, v| File.join(ENV["GEMS"], "#{n}-#{v}", "lib") }.select { File.directory?(_1) }
      gems = gem_paths.size
      paths += gem_paths
    end
    graph = Rubydex::Graph.new
    graph.load_config(Rubydex::Config.load(app))
    t0 = now
    errors = graph.index_all(paths)
    t1 = now
    graph.resolve
    t2 = now
    prefix = "file://#{app}/"
    resolved = 0
    unresolved = []
    graph.constant_references.each do |ref|
      loc = ref.location.to_display
      next unless loc.uri.start_with?(prefix)

      if ref.is_a?(Rubydex::ResolvedConstantReference)
        resolved += 1
      else
        unresolved << { name: ref.name, at: "#{loc.uri.delete_prefix(prefix)}:#{loc.start_line}" }
      end
    end
    File.write(File.join(out, "#{name}.json"), JSON.pretty_generate(
      app: name, rubydex: Rubydex::VERSION, gems:, documents: graph.documents.count, index_errors: errors.size,
      declarations: graph.declarations.count, diagnostics: graph.diagnostics.size,
      index_seconds: (t1 - t0).round(3), resolve_seconds: (t2 - t1).round(3), peak_rss_mb: rss_kb / 1024,
      references: graph.constant_references.count, method_references: graph.method_references.count,
      app_references: resolved + unresolved.size, unresolved_count: unresolved.size,
      unresolved: unresolved.sort_by { _1[:name] }))
    puts "#{name}: docs=#{graph.documents.count} index=#{(t1 - t0).round(2)}s resolve=#{(t2 - t1).round(2)}s " \
      "rss=#{rss_kb / 1024}MB refs=#{resolved + unresolved.size} unresolved=#{unresolved.size}"
  end
  Process.wait(pid)
end
