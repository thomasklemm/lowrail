# frozen_string_literal: true
# Encoding differential for TO1: tag(), void and self-closing tag.* elements and the helpers built on them, with
# names, keys and values in many encodings and coderanges, one and two attributes, in every position and attribute
# kind. Prints the result's class, encoding, valid_encoding?, frozen?, html_safe? and bytes, or the exception.
#   bundle exec ruby enc_probe.rb <rails checkout>
rails = ARGV.fetch(0)
%w[activesupport actionview actionpack activemodel].each { |c| $LOAD_PATH.unshift(File.join(rails, c, "lib")) }
require "active_support"
require "active_support/core_ext"
require "action_view"
require "action_controller"

V = ActionView::Base.with_empty_template_cache.with_view_paths([])
V.define_singleton_method(:protect_against_forgery?) { false }

def describe(r)
  return r.inspect unless r.is_a?(String)
  "#{r.class} enc=#{r.encoding} valid=#{r.valid_encoding?} frozen=#{r.frozen?} safe=#{r.html_safe?} #{r.b.inspect}"
end

N = 0
def show(label)
  out = begin
    describe(yield)
  rescue Exception => e # rubocop:disable Lint/RescueException
    "#{e.class}: #{e.message[0, 200]}"
  end
  puts "#{label}\t#{out}"
end

def s(bytes, enc) = bytes.b.force_encoding(enc).freeze

# 7-bit, valid non-ASCII and invalid bytes in each encoding; US-ASCII and ASCII-8BIT have no valid non-ASCII case.
VALUES = {
  "utf8-7" => s("ab", "UTF-8"), "utf8-ok" => s("caf\u00e9", "UTF-8"), "utf8-bad" => s("a\xFF", "UTF-8"),
  "ascii-7" => s("ab", "US-ASCII"), "ascii-bad" => s("caf\u00e9", "US-ASCII"), "ascii-bad2" => s("\xFF", "US-ASCII"),
  "bin-7" => s("ab", "ASCII-8BIT"), "bin-hi" => s("caf\u00e9", "ASCII-8BIT"),
  "l1-7" => s("ab", "ISO-8859-1"), "l1-ok" => s("caf\xE9", "ISO-8859-1"),
  "sjis-ok" => s("\x82\xA0", "Shift_JIS"), "sjis-bad" => s("\x82", "Shift_JIS"),
  "eucjp-7" => s("ab", "EUC-JP"), "w1252-ok" => s("\x80", "Windows-1252"),
  "u16" => "ab".encode("UTF-16LE").freeze, "empty-ascii" => s("", "US-ASCII"), "empty-bin" => s("", "ASCII-8BIT"),
  "quote-ascii-bad" => s("\"caf\u00e9<", "US-ASCII"), "sym" => :"caf\u00e9",
}
TEMPLATES = {
  "attr" => ->(v) { { id: v } },
  "attr2nd" => ->(v) { { id: "x", title: v } },
  "data" => ->(v) { { data: { k: v } } },
  "aria" => ->(v) { { aria: { k: v } } },
  "class-arr" => ->(v) { { class: ["a", v] } },
  "key" => ->(v) { { (v.is_a?(String) ? v.dup : v) => "x" } },
  "data-key" => ->(v) { { data: { (v.is_a?(String) ? v.dup : v) => "x" } } },
  "hidden" => ->(v) { { hidden: v } },
  "noescape" => ->(v) { [{ id: v }, false] },
}
CALLS = {
  "tag" => ->(o, esc) { V.tag(:input, o, false, esc) },
  "tag-str-name" => ->(o, esc) { V.tag("input", o, false, esc) },
  "tag-open" => ->(o, esc) { V.tag(:br, o, true, esc) },
  "tag.input" => ->(o, esc) { V.tag.input(**o.transform_keys { |k| k.is_a?(Symbol) ? k : k.to_s.to_sym }, escape: esc) },
  "tag.path" => ->(o, esc) { V.tag.path(**o.transform_keys { |k| k.is_a?(Symbol) ? k : k.to_s.to_sym }, escape: esc) },
  "tag.div" => ->(o, esc) { V.tag.div("c", **o.transform_keys { |k| k.is_a?(Symbol) ? k : k.to_s.to_sym }, escape: esc) },
  "content_tag" => ->(o, esc) { V.content_tag(:p, "c", o, esc) },
  "attributes" => ->(o, _) { V.tag.attributes(o) },
}

VALUES.each do |vn, v|
  TEMPLATES.each do |tn, t|
    o, esc = t.(v)
    esc = true if esc.nil?
    CALLS.each { |cn, c| show("#{cn} #{tn} #{vn}") { c.(o, esc) } }
  end
end

# Two values: the encoding of the first non-7-bit part decides, and incompatible parts raise.
VALUES.each do |an, a|
  VALUES.each do |bn, b|
    o = { id: a, title: b }
    %w[tag tag.input tag.path content_tag].each { |cn| show("pair #{cn} #{an} #{bn}") { CALLS[cn].(o, true) } }
  end
end

# Names in other encodings.
names = { "utf8-ok" => s("caf\u00e9-x", "UTF-8"), "l1-ok" => s("caf\xE9-x", "ISO-8859-1"),
          "ascii-7" => s("input", "US-ASCII"), "bin-7" => s("input", "ASCII-8BIT"), "ascii-bad" => s("caf\u00e9", "US-ASCII"),
          "bin-hi" => s("caf\u00e9", "ASCII-8BIT"), "sym-utf8" => :"caf\u00e9-x" }
names.each do |nn, n|
  VALUES.each do |vn, v|
    show("name #{nn} #{vn}") { V.tag(n, { id: v }) }
    show("name-open #{nn} #{vn}") { V.tag(n, { id: v }, true) }
  end
  show("name #{nn} none") { V.tag(n) }
end

# Helpers built on tag() and void elements.
VALUES.each do |vn, v|
  show("text_field_tag value #{vn}") { V.text_field_tag("q", v) }
  show("text_field_tag name #{vn}") { V.text_field_tag(v.is_a?(String) ? v.dup : v, "x") }
  show("hidden_field_tag #{vn}") { V.hidden_field_tag("q", v) }
  show("submit_tag #{vn}") { V.submit_tag(v) }
  show("check_box_tag #{vn}") { V.check_box_tag("c", v) }
  show("image_tag alt #{vn}") { V.image_tag("/a.png", alt: v) }
  show("image_tag src #{vn}") { V.image_tag(v.is_a?(String) ? "/#{v.b}".force_encoding(v.encoding) : v) }
  show("tag.img #{vn}") { V.tag.img(src: "/a.png", alt: v) }
  show("tag.meta #{vn}") { V.tag.meta(content: v) }
end
