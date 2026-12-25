# frozen_string_literal: true

IDEAL = File.basename(ENV.fetch("UPSTREAM_BENCH_TREE")) == "ideal"

class Record
  if IDEAL
    def self._reflections = nil
  else
    def self._reflections = __class_attr__reflections
  end
  def self.__class_attr__reflections = nil
end

classes = Array.new(12) { Class.new(Record) }
UpstreamBench.report("inherited") { classes.each { |klass| klass._reflections } }

class Path
  def set_path(path) = @path = path
  protected :set_path unless IDEAL
  def merge(base, path) = base.set_path(path)
end

uri = Path.new
base = Path.new
UpstreamBench.report("protected") { uri.merge(base, "/") }

class Attributes
  def value! = 5
  def cast_value(name, index) = yield self

  if IDEAL
    def value_at!(index, name) = cast_value(name, index) { |attr| attr.value! }
  else
    def value_at!(index, name) = cast_value(name, index, &:value!)
  end
end

attrs = Attributes.new
UpstreamBench.report("symbol") { attrs.value_at!(1, "id") }
