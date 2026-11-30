require "json"

tree = ARGV.fetch(0)
%w[activesupport actionview actionpack].reverse_each { |name| $LOAD_PATH.unshift(File.join(tree, name, "lib")) }
require "action_dispatch"
require "action_view"

symbols = Mime.symbols
results = {}
symbols.each do |format|
  reader, writer = IO.pipe
  pid = fork do
    reader.close
    context = ActionView::LookupContext.new([], locale: [:en], formats: [:html], variants: [], handlers: [:erb])
    before = { base_pending: !!ActionView.autoload?(:Base), validator: ActionView::Template::Types.name }
    begin
      context.formats = [format, "*/*"]
      result = { formats: context.formats, fallback: context.html_fallback_for_js }
    rescue => error
      result = { error: error.class.name, message: error.message }
    end
    writer.write(JSON.generate(before: before, result: result,
      after: { base_pending: !!ActionView.autoload?(:Base), validator: ActionView::Template::Types.name }))
    writer.close
    exit! 0
  end
  writer.close
  results[format] = JSON.parse(reader.read)
  reader.close
  Process.wait(pid)
  raise "child failed" unless $?.success?
end

puts JSON.pretty_generate(ruby: RUBY_DESCRIPTION, results: results)
