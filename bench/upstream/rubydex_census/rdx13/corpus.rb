$:.unshift File.join(ARGV[0], "lib")
require "rubydex"
out = ARGV[1]; Dir.mkdir(out) unless Dir.exist?(out)
ARGV[2..].each do |app|
  Process.wait(fork do
    app = File.expand_path(app); g = Rubydex::Graph.new
    g.load_config(Rubydex::Config.load(app))
    g.index_all(Dir.children(app).map { File.join(app, _1) }.select { File.directory?(_1) || Rubydex::Graph::INDEXABLE_EXTENSIONS.include?(File.extname(_1)) })
    g.resolve
    lines = g.constant_references.map { |r| l = r.location.to_display; "ref #{l.uri.delete_prefix("file://#{app}/")}:#{l.start_line}:#{l.start_column} #{r.is_a?(Rubydex::ResolvedConstantReference) ? "-> #{r.declaration.name}" : "? #{r.name}"}" }
    lines += g.declarations.map { "decl #{_1.name}" } + g.diagnostics.map { l = _1.location.to_display; "diag #{_1.rule} #{l.uri.delete_prefix("file://#{app}/")}:#{l.start_line}:#{l.start_column}" }
    lines += g.dead_code_candidates.map { "dead #{_1.name}" }
    File.write(File.join(out, File.basename(app)), lines.map { _1.gsub("file://#{app}/", "") }.sort.join("\n") + "\n")
  end)
  warn "#{File.basename(app)} failed" unless $?.success?
end
