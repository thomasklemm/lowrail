require 'loofah'
def string_only(ns,html)
  doc = ns::Document.superclass.new
  doc.encoding = html.encoding.name
  frag = ns::DocumentFragment.new(doc,html)
  scrubber = Loofah::Scrubbers::Prune.new
  frag.children.each { |n| scrubber.traverse(n) }
  [frag.to_s,frag.children.respond_to?(:scrub!)]
end
[Loofah::HTML4, Loofah::HTML5, Loofah::XML].each do |ns|
  ['<p onclick="bad">x<script>bad</script></p>', '<a>é</a>', '<div><strong>foo</strong></div>', 'text', ''].each do |html|
    expected = ns::DocumentFragment.parse(html).scrub!(:prune).to_s
    actual, exposed = string_only(ns,html)
    p [ns,expected,actual,exposed]
  end
end
