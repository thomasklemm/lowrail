# frozen_string_literal: true

require "set"

module RubydexRails
  # Constants of the app that no live code reaches, where live code is code outside any class or module body (scripts,
  # initializers, routes, specs), the add-on's entry points, gems and core. A reference made inside the body of a class,
  # module or constant value keeps its target alive only while that owner is alive, and a live constant keeps its
  # namespaces alive. Rubydex's own query counts every reference; this one ignores references from dead code.
  #
  #   RubydexRails.apply(graph, root)
  #   RubydexRails::Reachability.new(graph, root).dead  # => ["Unused", "OnlyUsedByUnused", ...]
  class Reachability
    KINDS = %w[Class Module Constant ConstantAlias].freeze

    # roots: also count references from files matching this pattern (e.g. tests) as live, or drop them with nil.
    def initialize(graph, root, test_roots: true)
      @graph = graph
      @prefix = "file://#{File.expand_path(root)}/"
      @test_roots = test_roots
    end

    def dead
      @dead ||= begin
        app, spans = app_declarations
        edges = Hash.new { |h, k| h[k] = Set.new }
        live = Set.new
        @graph.constant_references.each do |reference|
          next unless reference.is_a?(Rubydex::ResolvedConstantReference)

          target = reference.declaration.name
          next unless app.include?(target)

          location = reference.location.to_display
          next if !@test_roots && test?(location.uri)

          owner = innermost(spans[location.uri], location)
          app.include?(owner) ? edges[owner] << target : live << target
        end
        app.each_key do |name|
          edges[name] << owner_of(name) if app.include?(owner_of(name))
        end
        queue = live.to_a
        while (name = queue.pop)
          edges[name].each { queue << _1 if live.add?(_1) }
        end
        app.keys.reject { live.include?(_1) || _1.include?("<") || (!@test_roots && app[_1] == :test) }.sort
      end
    end

    private

    # { name => true or :test } for constants defined only in the app (or only in its tests), and per URI the source spans
    # of every constant definition. A constant a gem or core also defines (a reopened String) is always live.
    def app_declarations
      app = {}
      spans = Hash.new { |h, k| h[k] = [] }
      @graph.declarations.each do |declaration|
        next unless KINDS.include?(declaration.class.name.split("::").last)

        locations = declaration.definitions.map { _1.location.to_display }
        files = locations.map(&:uri).reject { _1.start_with?("rails-addon:") }
        if files.any? && files.all? { _1.start_with?(@prefix) }
          app[declaration.name] = files.all? { test?(_1) } ? :test : true
        end
        locations.each { spans[_1.uri] << [_1, declaration.name] }
      end
      [app, spans]
    end

    def innermost(spans, location)
      position = [location.start_line, location.start_column]
      spans&.select { |span, _| ([span.start_line, span.start_column] <=> position) <= 0 && ([span.end_line, span.end_column] <=> position) >= 0 }
        &.min_by { |span, _| [span.end_line - span.start_line, span.end_column - span.start_column] }&.last
    end

    def owner_of(name) = name.rpartition("::").first

    def test?(uri) = uri.start_with?(@prefix) && uri.delete_prefix(@prefix).match?(%r{(?:\A|/)(?:test|spec)/})
  end
end
