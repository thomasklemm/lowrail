# frozen_string_literal: true

# Run from activerecord with -Itest and the component lib directories on the load path.
require "cases/helper"
require "arel/collectors/composite"
require "arel/collectors/sql_string"
require "arel/collectors/bind"

if ENV["ACP_BASE"]
  module Original
    module_eval File.read(ENV.fetch("ACP_BASE")), ENV.fetch("ACP_BASE")
  end

  module Compare
    def initialize(left, right)
      super
      @shadow = Original::Arel::Collectors::Composite.new(Arel::Collectors::SQLString.new, Arel::Collectors::Bind.new)
      check_flags
    end

    def check_flags
      raise "flags" unless retryable.equal?(@shadow.retryable) && preparable.equal?(@shadow.preparable)
    end

    def retryable=(arg)
      result = super
      @shadow.retryable = arg
      check_flags
      result
    end

    def preparable=(arg)
      result = super
      @shadow.preparable = arg
      check_flags
      result
    end

    def <<(arg)
      result = super
      @shadow << arg
      check_flags
      result
    end

    def add_bind(bind, &block)
      result = super(bind) { |i| @index = i; @placeholder = block.call(i) }
      @shadow.add_bind(bind) { |i| raise unless @index == i; @placeholder }
      result
    end

    def add_binds(binds, mapper = nil, &block)
      mapped = []
      sql = []
      capture = ->(v) { mapped << [v, mapper.call(v)]; mapped.last.last } if mapper
      result = super(binds, capture) { |i| sql << [i, block.call(i)]; sql.last.last }
      replay = ->(v) { arg, value = mapped.shift; raise unless arg.equal?(v); value } if mapper
      @shadow.add_binds(binds, replay) { |i| index, text = sql.shift; raise unless i == index; text }
      raise unless sql.empty? && mapped.empty?
      result
    end

    def value
      actual = super
      sql, binds = @shadow.value
      check_flags
      unless sql.encoding == actual.first.encoding && sql == actual.first && binds.size == actual.last.size &&
          binds.each_with_index.all? { |v, i| v.equal?(actual.last[i]) }
        raise "SQL or binds differ"
      end
      $checked += 1 if Ractor.current == Ractor.main
      actual
    end
  end
  $checked = 0
  Arel::Collectors::Composite.prepend(Compare)
  Minitest.after_run { puts "Compared #{$checked} composite results" }
end

files = Dir["test/cases/**/*_test.rb"].reject { _1.include?("/adapters/") }
files.concat Dir["test/cases/adapters/#{ENV.fetch('ARCONN')}/**/*_test.rb"]
files.each { require File.expand_path(_1) }
