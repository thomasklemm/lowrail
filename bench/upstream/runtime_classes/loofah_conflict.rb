# The same dispatch with a competing scrub!: lines are plain, a DocumentFragment subclass, and scrub! patched into Nokogiri::XML::Node.
# On 4d6fe93 all three are <p>x</p>; with loofah.patch the last two come back unsanitized.
require "loofah"
H='<p onclick="bad">x<script>bad</script></p>'
class F < Loofah::HTML5::DocumentFragment; def scrub!(*) = self; end
puts Loofah.html5_fragment(H).scrub!(:prune).to_s, F.new(Loofah::HTML5::Document.new, H).scrub!(:prune).to_s
Nokogiri::XML::Node.class_eval { def scrub!(*) = self }
puts Loofah.html5_fragment(H).scrub!(:prune).to_s
