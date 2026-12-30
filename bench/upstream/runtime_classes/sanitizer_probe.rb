# frozen_string_literal: true

# Differential probe for RHS1: prints one line per input and case, to diff between two rails-html-sanitizer checkouts.
#   ruby sanitizer_probe.rb CHECKOUT [MODE] [INPUTS.json]   MODE: a key of MODES, which patches the process first
# INPUTS.json holds [base64, encoding name] pairs, for example every string the gems' own suites sanitize.
$LOAD_PATH.unshift File.join(File.expand_path(ARGV.fetch(0)), "lib")
require "digest"
require "json"
require "loofah"
require "rails-html-sanitizer"
mode = ARGV[1] || "plain"

NODE = Loofah::ScrubBehavior::Node
SAFE = [Rails::HTML4::SafeListSanitizer, Rails::HTML5::SafeListSanitizer].freeze
SEEN = Hash.new(0)
MODES = {
  "plain" => -> { },
  # Another library's scrub! on Nokogiri's own classes. It does nothing, so winning over Loofah's means no sanitizing.
  "nokogiri_scrub" => -> { [Nokogiri::XML::Node, Nokogiri::XML::NodeSet].each { _1.class_eval { def scrub!(*) = self } } },
  # An app's own decorator, applied after Loofah's.
  "app_decorator" => lambda {
    mod = Module.new { def scrub!(s) = (SEEN[name] += 1; super) }
    [Loofah::HTML4::Document, Loofah::HTML5::Document].each { |d| d.prepend(Module.new { define_method(:initialize) { |*a| super(*a); decorators(Nokogiri::XML::Node) << mod } }) }
  },
  "patched_loofah" => -> { NODE.class_eval { alias_method :old_scrub!, :scrub!; def scrub!(s) = (SEEN[name] += 1; old_scrub!(s)) } },
  "prepended_step" => -> { SAFE.each { |k| k.prepend(Module.new { def scrub(f, o = {}) = super.tap { _1.css("p, div").scrub!(:whitewash) } }) } },
  "reopened_concern" => -> { Rails::HTML::Concern::Scrubber::SafeList.class_eval { def scrub(f, o = {}) = f.scrub!(Rails::HTML::TextOnlyScrubber.new) } },
}.freeze
MODES.fetch(mode).call

class NodeCaller < Rails::HTML::PermitScrubber
  def scrub(node)
    node.children.scrub!(:nofollow) if node.name == "div"
    node.scrub!(:prune) if node.name == "span"
    super
  end
end
class Asks < Loofah::Scrubber
  def scrub(node) = (node.remove if node.element? && !(node.respond_to?(:scrub!) && node.children.respond_to?(:scrub!)); CONTINUE)
end
def permit(klass = Rails::HTML::PermitScrubber, tags: nil, attributes: nil, **options)
  klass.new(**options).tap { |s| s.tags = tags if tags; s.attributes = attributes if attributes }
end
module PrivateHook
  private def skip_node?(node) = (node.children.scrub!(:whitewash) if node.name == "p"; super)
end
def singleton(&block) = permit(tags: %w[p b a div]).tap { |s| s.define_singleton_method(:allowed_node?, &block) }

SCRUBBERS = Loofah::Scrubbers::MAP.keys.to_h { |k| [k, -> { k }] }.merge(
  permit: -> { permit }, permit_tags: -> { permit(tags: %w[p b svg a script style]) }, permit_attributes: -> { permit(attributes: %w[href style onerror]) },
  permit_both: -> { permit(tags: %w[a div img math], attributes: %w[src style xlink:href]) }, permit_prune: -> { permit(prune: true, tags: %w[p div a]) },
  target: -> { permit(Rails::HTML::TargetScrubber, tags: %w[a script b]) }, target_attributes: -> { permit(Rails::HTML::TargetScrubber, attributes: %w[href src]) },
  target_prune: -> { permit(Rails::HTML::TargetScrubber, prune: true, tags: %w[div span]) }, text_only: -> { Rails::HTML::TextOnlyScrubber.new },
  subclass: -> { permit(NodeCaller, tags: %w[p div span a]) }, asks: -> { Asks.new }, singleton: -> { singleton { |n| n.scrub!(:strip); n.name != "a" } },
  private_hook: -> { permit(tags: %w[p b a], attributes: %w[href class onclick]).extend(PrivateHook) },
  block: -> { Loofah::Scrubber.new { |n| n.children.scrub!(:strip) if n.name == "div"; n.remove if n.name == "script" } }, wrong: -> { Object },
).freeze
OPTIONS = { none: {}, tags: { tags: %w[p b i div table tr td svg style] }, attributes: { attributes: %w[href onclick style] },
  both: { tags: %w[a img form input noscript math], attributes: %w[href src action name] }, bad: { tags: 1 }, set: { tags: Set["b"], attributes: Set[] } }.freeze

# A subclass starts without allowed lists, which means Loofah's :strip, so these get the parent's.
subclass = ->(k, &body) { Class.new(k) { self.allowed_tags = k.allowed_tags; self.allowed_attributes = k.allowed_attributes; class_eval(&body) } }
def namespaced(v)
  Rails::HTML.const_set("Own#{v.name[/\w+\z/]}", Class.new(v::SafeListSanitizer) {
    self.allowed_tags = superclass.allowed_tags; self.allowed_attributes = superclass.allowed_attributes
    def scrub(f, o = {}) = super.tap { _1.css("p, div").scrub!(:whitewash) }
  }).new
end
def own_link(v)
  v::LinkSanitizer.new.tap { |s| s.instance_variable_get(:@link_scrubber).extend(PrivateHook) }
end
SANITIZERS = [Rails::HTML4, Rails::HTML5].flat_map { |v|
  safe = v::SafeListSanitizer
  fragment = Class.new("Loofah::#{v.name[/\w+\z/]}::DocumentFragment".then { Object.const_get(_1) }) { def scrub!(*) = self }
  document = "Loofah::#{v.name[/\w+\z/]}::Document".then { Object.const_get(_1) }
  { full: v::FullSanitizer.new, link: v::LinkSanitizer.new, safe: safe.new, prune: safe.new(prune: true),
    strip_subclass: Class.new(safe) { def scrub(f, o = {}) = super.tap { |x| x.css("p").scrub!(:whitewash) } }.new,
    plain_subclass: subclass.(safe) { }.new,
    no_lists: subclass.(safe) { def allowed_tags(_) = nil; def allowed_attributes(_) = nil }.new,
    after_scrub: subclass.(safe) { def scrub(f, o = {}) = super.tap { |x| x.css("p, div").each { |n| n.scrub!(:whitewash) } } }.new,
    after_parse: subclass.(safe) { def parse_fragment(h) = super.tap { |x| x.css("div").scrub!(:prune) } }.new,
    serialize: subclass.(safe) { def serialize(f) = (f.children.scrub!(:whitewash); super) }.new,
    singleton: safe.new.tap { |s| def s.scrub(f, o = {}) = super.tap { |x| x.xpath(".//*").scrub!(:nofollow) } },
    namespaced: namespaced(v), own_link: own_link(v),
    encode: subclass.(safe) { private def properly_encode(f, o) = (f.css("p, div").scrub!(:whitewash); super) }.new,
    link_scrubber: v::LinkSanitizer.new.tap { _1.instance_variable_set(:@link_scrubber, permit(NodeCaller, tags: %w[div span])) },
    fragment_class: subclass.(safe) { define_method(:parse_fragment) { |h| d = document.new; d.encoding = h.encoding.name; fragment.new(d, h) } }.new,
    document: subclass.(safe) { define_method(:parse_fragment) { |h| document.parse(h) } }.new,
  }.map { |name, s| ["#{v.name[/\w+\z/]} #{name}", s] }
}.to_h.freeze

PIECES = ["<p>a <b>b</b></p>", "<script>alert(1)</script>", "text &amp; more", " ", "\n", "<a href='javascript:x'>l</a>", "<!-- c -->",
  "<div onclick=x><span>x<i>y</i></span></div>", "<img src=x onerror=1>", "<table><tr><td>1", "</div>", "<svg><a xlink:href='#x'>s</a></svg>",
  "<style>p{}</style>", "é\u{1f600}", "<br>", "<template><p>t</p></template>", "<form action='/x'><input></form>", "<x>loose</x>",
  "<math><mi><mglyph><style><img src=x onerror=1></style></mglyph></mi></math>", "<svg><style><![CDATA[</style><img src onerror=1>]]></style></svg>",
  "<noscript><p title=\"</noscript><img src=x onerror=1>\"></noscript>", "<body onload=x>", "<html><head><title>t</title></head><body>b</body></html>",
  "<![CDATA[<script>1</script>]]>", "&lt;script&gt;", "<p style='color:red;background:url(x)'>s", "<select><option>o", "\0", "<", "<!DOCTYPE html>", "a", "b"].freeze
random = Random.new(42)
inputs = ["", "<", "plain"] + PIECES + PIECES.product(["a", "<x>y</x>", "<script>1</script>"]).map(&:join) +
  Array.new(1500) { Array.new(random.rand(2..8)) { PIECES[random.rand(PIECES.size)] }.join }
inputs += inputs.first(250).flat_map { |s|
  ["ISO-8859-1", "Windows-1252", "Shift_JIS", "UTF-16LE", "UTF-16BE", "US-ASCII"].map { |e| s.encode(e, undef: :replace, invalid: :replace) } +
    [s.b, "#{s}\xFF\xC3<b>z</b>".dup.force_encoding("UTF-8"), "#{s}\xE9".dup.force_encoding("ISO-8859-1")] }
inputs += JSON.parse(File.read(ARGV[2])).map { |s, e| s.unpack1("m0").force_encoding(e) } if ARGV[2]
inputs = inputs.first(700) + inputs.last(300) unless mode == "plain"

def try
  out = yield
  "#{out.class} #{out.encoding if out.is_a?(String)} #{out.is_a?(String) ? out.b.inspect : out.inspect}"
rescue StandardError => e
  "#{e.class}: #{e.message.b.gsub(/0x\h+/, "0x")[0, 120]}"
end

rows = 0
emit = lambda do |i, label, value|
  rows += 1
  puts "#{i}\t#{label}\t#{ENV["FULL"] ? value : Digest::SHA256.hexdigest(value)[0, 16]}"
end
inputs.each_with_index do |html, i|
  SANITIZERS.each { |name, s| emit.(i, name, try { s.sanitize(html) }) }
  %w[4 5].each do |v|
    s = SANITIZERS.fetch("HTML#{v} safe")
    SCRUBBERS.each { |name, make| emit.(i, "HTML#{v} scrubber #{name}", try { s.sanitize(html, scrubber: make.call) }) }
    OPTIONS.each { |name, o| emit.(i, "HTML#{v} options #{name}", try { s.sanitize(html, o) }) }
    [nil, false, [], %w[b], "b", :b, 1, true, { "scrubber" => :prune }].each do |o|
      %w[full link safe].each { |k| emit.(i, "HTML#{v} #{k} options #{o.inspect}", try { SANITIZERS.fetch("HTML#{v} #{k}").sanitize(html, o) }) }
    end if i < 60
    %w[fragment document].each { |k| emit.(i, "HTML#{v} direct #{k}", try { s.scrub(Loofah.public_send("html#{v}_#{k}", html)).css("p").scrub!(:prune).to_s }) }
  end
end
$stderr.puts "#{mode}: #{inputs.size} inputs, #{rows} rows, calls #{SEEN.values.sum}"
puts "calls\t#{SEEN.sort_by { _1.to_s }}" if mode != "plain" && !SEEN.empty?
