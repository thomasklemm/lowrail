# Edit (add a comment to) each app file that defines an extended module, once, and count classes and modules that lose their singleton class.
# ruby lost18.rb WORKTREE APP...
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
ARGV[1..].each do |app|
  pid = fork do
    $stderr.reopen("/dev/null")
    g = Rubydex::Graph.new; src = Dir.glob("#{app}/**/*.{rb,rake}").sort.to_h { [_1, File.read(_1)] }.select { _2.valid_encoding? }
    src.each { |f, s| g.index_source("file://#{f}", s, "ruby") }; g.resolve
    files = g.declarations.select { |d| d.is_a?(Rubydex::Module) && d.descendants.any? { _1.is_a?(Rubydex::SingletonClass) && !_1.name.start_with?(d.name + "::<") } }.flat_map { |d| d.definitions.map { _1.location.uri.delete_prefix("file://") } }.uniq.select { src.key?(_1) }
    names = -> { g.declarations.select { _1.is_a?(Rubydex::SingletonClass) }.map(&:name).sort }
    before = names.call; hit = 0; lost = []
    files.each { |f| b = names.call; g.index_source("file://#{f}", src[f] + "\n# edited\n", "ruby"); g.resolve; l = b - names.call; hit += 1 if l.any?; lost |= l }
    puts "#{File.basename(app)}: singletons=#{before.size} files edited=#{files.size}, edits that lose one=#{hit}, singletons lost=#{lost.size} e.g. #{lost.first(2)}"; $stdout.flush; exit!(0)
  end
  Process.wait(pid); puts "#{File.basename(app)}: CRASH" unless $?.success?
end
