# OO1 differential probe: run against Rails main and the branch, then diff the output.
#   ruby -I TREE/activesupport/lib bench/upstream/oo1/oo1_probe.rb > OUT
# Lines start with "read" (must be identical) or "ext" (calls to _get from outside an OrderedOptions and
# introspection, where the change is expected).
require "active_support"
require "active_support/ordered_options"
require "active_support/configurable"

OO = ActiveSupport::OrderedOptions
IO_ = ActiveSupport::InheritableOptions
$out = []
def t
  r = yield
  r.inspect
rescue Exception => e
  "#{e.class}: #{e.message.sub(/0x\h+/, "0x")[0, 80]}"
end
def line(kind, label, &b) = $out << "#{kind}\t#{label}\t#{t(&b)}"

class SubOO < OO; end
class BracketOO < OO
  def [](key) = super(key.to_s.downcase.to_sym)
end
class PublicGetOO < OO
  def _get(k) = "sub-public:#{k}"
end
class ProtectedGetOO < OO
  def _get(k) = "sub-protected:#{k}"
  protected :_get
end
class PrivateGetOO < OO
  def _get(k) = "sub-private:#{k}"
  private :_get
end
class ReexportProtectedOO < OO
  protected :_get # contrived: re-exports the inherited alias in a subclass
end
class MissingOO < OO
  def method_missing(name, *args) = "mm:#{name}:#{args.inspect}"
end
module GetExt
  def _get(k) = "ext:#{super}"
end
class PrependOO < OO
  prepend GetExt
end
class CountingKey
  attr_reader :n
  def initialize(s) = (@s, @n = s, 0)
  def to_sym = (@n += 1; @s.to_sym)
end

def filled(klass)
  o = klass.new
  o[:a] = 1
  o[:b] = nil
  o[:c] = false
  o["d"] = "x"
  o[:_get] = "key named _get"
  o
end

parents = {
  "OrderedOptions" => -> { filled(OO) },
  "SubOO" => -> { filled(SubOO) },
  "BracketOO" => -> { filled(BracketOO) },
  "PublicGetOO" => -> { filled(PublicGetOO) },
  "ProtectedGetOO" => -> { filled(ProtectedGetOO) },
  "PrivateGetOO" => -> { filled(PrivateGetOO) },
  "MissingOO" => -> { filled(MissingOO) },
  "PrependOO" => -> { filled(PrependOO) },
  "extend GetExt" => -> { filled(OO).extend(GetExt) },
  "singleton public _get" => -> { o = filled(OO); def o._get(k) = "single:#{k}"; o },
  "singleton private _get" => -> { o = filled(OO); def o._get(k) = "single-private:#{k}"; o.singleton_class.send(:private, :_get); o },
  "frozen OrderedOptions" => -> { filled(OO).freeze },
  "Inheritable(OO)" => -> { i = IO_.new(filled(OO)); i[:e] = 5; i },
  "Inheritable(Inheritable(OO))" => -> { IO_.new(IO_.new(filled(OO))) },
  "frozen Inheritable(OO)" => -> { IO_.new(filled(OO)).freeze },
  "Hash" => -> { { a: 1, b: nil, c: false, d: "x", _get: "key named _get" } },
  "nil" => -> { nil },
}
parents["ReexportProtectedOO (contrived)"] = -> { filled(ReexportProtectedOO) }
parents["singleton protected _get (contrived)"] = -> { o = filled(OO); o.singleton_class.send(:protected, :_get); o }

parents.each do |pname, make|
  [1, 2, 3].each do |depth|
    parent = make.()
    child = parent
    depth.times { child = IO_.new(child) }
    label = "#{pname} depth #{depth}"
    kind = pname.include?("contrived") ? "ext" : "read"
    %i[a b c d e missing _get].each do |k|
      line(kind, "#{label} [#{k.inspect}]") { child[k] }
      line(kind, "#{label} [#{k.to_s.inspect}]") { child[k.to_s] }
      line(k == :_get ? "ext" : kind, "#{label} .#{k}") { child.public_send(k) }
      line(kind, "#{label} .#{k}!") { child.public_send(:"#{k}!") }
      line(kind, "#{label} .#{k}?") { child.public_send(:"#{k}?") }
      line(kind, "#{label} dig #{k}") { child.dig(k) }
      line(kind, "#{label} fetch #{k}") { child.fetch(k) }
      line(kind, "#{label} key? #{k}") { child.key?(k) }
      line(kind, "#{label} overridden? #{k}") { child.overridden?(k) }
      line(kind, "#{label} respond_to? #{k}") { child.respond_to?(k) }
    end
    line(kind, "#{label} values_at") { child.values_at(:a, :d, :missing) }
    line(kind, "#{label} to_h") { child.to_h }
    line(kind, "#{label} keys") { child.keys }
    line(kind, "#{label} inspect") { child.inspect }
    line(kind, "#{label} to_s") { child.to_s }
    line(kind, "#{label} ==") { child == { a: 1 } }
    line(kind, "#{label} dup[:a]") { child.dup[:a] }
    line(kind, "#{label} inheritable_copy[:a]") { child.inheritable_copy[:a] }
    line(kind, "#{label} each") { a = []; child.each { |k, v| a << [k, v] }; a }
    line(kind, "#{label} send(:_get, :a)") { child.send(:_get, :a) }
    line(kind, "#{label} respond_to?(:_get, true)") { child.respond_to?(:_get, true) }
    key = CountingKey.new("a")
    line(kind, "#{label} to_sym calls") { [child[key], key.n] }
    line(kind, "#{label} freeze then read") { c = IO_.new(make.()); c.freeze; [c[:a], c.frozen?] }
    late = make.()
    late_child = IO_.new(late)
    line(kind, "#{label} late parent write") { late[:z] = 9 unless late.nil? || late.frozen?; late_child[:z] } if depth == 1
    # External calls and introspection: the change is expected here.
    line("ext", "#{label} _get(:a)") { child._get(:a) }
    line("ext", "#{label} _get") { child._get }
    line("ext", "#{label} _get(:a, :b)") { child._get(:a, :b) }
    line("ext", "#{label} parent._get(:a)") { parent._get(:a) }
    line("ext", "#{label} public_send(:_get, :a)") { child.public_send(:_get, :a) }
    line("ext", "#{label} respond_to?(:_get)") { child.respond_to?(:_get) }
    line("ext", "#{label} public_methods") { child.public_methods.include?(:_get) }
    line("ext", "#{label} protected_methods") { child.protected_methods.include?(:_get) }
  end
end

# Configurable: class -> subclass -> instance, with compiled accessors (they call _get as an FCALL).
class Conf
  include ActiveSupport::Configurable
  config_accessor :compiled, default: "compiled"
  config.plain = "plain"
end
class SubConf < Conf
  config.sub_only = "sub"
end
inst = SubConf.new
[[Conf, "Conf"], [SubConf, "SubConf"], [inst, "instance"]].each do |obj, name|
  %i[compiled plain sub_only missing _get].each do |k|
    line(k == :_get ? "ext" : "read", "Configurable #{name} config.#{k}") { obj.config.public_send(k) }
    line("read", "Configurable #{name} config[#{k}]") { obj.config[k] }
  end
end
line("read", "Configurable instance accessor") { inst.compiled }
line("read", "Configurable late class write") { SubConf.config.plain = "late"; [inst.config.plain, Conf.config.plain] }
line("ext", "OrderedOptions public_method_defined?") { OO.public_method_defined?(:_get) }
line("ext", "OrderedOptions protected_method_defined?") { OO.protected_method_defined?(:_get) }
line("read", "standalone require") { `#{RbConfig.ruby} -I #{$LOAD_PATH.grep(/activesupport\/lib/).first} -e 'require "active_support/ordered_options"; o = ActiveSupport::OrderedOptions.new; o.a = 1; p ActiveSupport::InheritableOptions.new(o).a'`.strip }

puts $out
