# frozen_string_literal: true

# Differential probe for including Loofah's scrub! into Nokogiri's nodes instead of decorating each node. Prints one
# line per case, to diff between two checkouts.   ruby loofah_probe.rb CHECKOUT [RAILS_HTML_SANITIZER_LIB]
$LOAD_PATH.unshift File.join(File.expand_path(ARGV.fetch(0)), "lib")
$LOAD_PATH.unshift File.expand_path(ARGV[1]) if ARGV[1]
require "loofah"
require "rails-html-sanitizer"

pieces = ["<p>a <b>b</b></p>", "<script>alert(1)</script>", "text &amp; more", "<a href='javascript:x'>l</a>", "<!-- c -->",
  "<div><span>x<i>y</i></span></div>", "<img src=x onerror=1>", "<table><tr><td>1", "</div>", "<svg><a xlink:href='#x'>s</a></svg>",
  "<style>p{}</style>", "é\u{1f600}", "<br>", "<template><p>t</p></template>", "<form action='/x'><input></form>"]
random = Random.new(42)
inputs = ["", " ", "<", "plain"] + Array.new(400) { Array.new(random.rand(1..6)) { pieces[random.rand(pieces.size)] }.join }
scrubbers = %i[escape prune strip whitewash nofollow noopener noreferrer targetblank newline_block_elements unprintable double_breakpoint]
sanitizers = [Rails::HTML4::Sanitizer, Rails::HTML5::Sanitizer].flat_map { |v| [v.full_sanitizer.new, v.link_sanitizer.new, v.safe_list_sanitizer.new] }

def try
  yield
rescue StandardError => e
  "#{e.class}: #{e.message[0, 80]}"
end

require "digest"
inputs.each_with_index do |html, i|
  row = [i]
  %i[html4_fragment html5_fragment html4_document html5_document].each do |kind|
    parse = -> { Loofah.public_send(kind, html) }
    scrubbers.each { |s| row << try { parse.().scrub!(s).to_s } }
    row << try { parse.().text } << try { parse.().to_text } << try { parse.().css("p, div").scrub!(:strip).to_s }
    row << try { doc = parse.(); doc.traverse { |n| n.scrub!(:prune) if n.name == "span" }; doc.to_s }
    row << try { doc = parse.(); doc.dup.scrub!(:prune).to_s + doc.to_s }
    row << try { doc = parse.(); doc.children.map(&:class).inspect }
  end
  row << try { Loofah.xml_fragment(html).scrub!(:prune).to_s } << try { Loofah.xml_document("<r>#{html}</r>").scrub!(:prune).to_s }
  sanitizers.each { |s| row << try { s.sanitize(html).inspect } }
  puts "#{i} #{row.map { Digest::SHA256.hexdigest(_1.to_s)[0, 10] }.join(" ")}"
end

# The one intended difference: nodes of plain Nokogiri documents.
node = Nokogiri::HTML5.fragment("<p>x</p>").at_css("p")
puts "plain node responds to scrub!: #{node.respond_to?(:scrub!)}"
puts "plain node set responds to scrub!: #{node.children.respond_to?(:scrub!)}"
fragment = Loofah.html5_fragment("<p>x</p>")
puts "loofah node: #{fragment.at_css("p").respond_to?(:scrub!)} #{fragment.at_css("p").clone.respond_to?(:scrub!)} #{fragment.document.create_element("i").respond_to?(:scrub!)}"
custom = Module.new { def hello = "hello" }
document = Loofah.html5_document("<p>x</p>")
document.decorators(Nokogiri::XML::Node) << custom
puts "own decorator: #{try { document.at_css("p").hello }}"
slop = Loofah.html4_document("<html><body><p>x</p></body></html>").slop!
puts "slop: #{try { slop.html.body.p.text }} #{try { slop.html.body.p.scrub!(:strip).to_s }}"
subclass = Class.new(Loofah::HTML4::DocumentFragment) { def scrub!(*) = "subclass" }
puts "fragment subclass's own scrub!: #{try { subclass.new(Loofah::HTML4::Document.new, "<p>x</p>").scrub!(:strip).to_s }}"
