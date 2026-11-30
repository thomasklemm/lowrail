# frozen_string_literal: true

require "prism"
require "set"
require "active_support/inflector"

# Feeds Rails conventions to a rubydex graph as synthetic references, without booting the app.
#
#   graph.index_all(paths); graph.resolve
#   RubydexRails.apply(graph, root)
#
# The resolved graph supplies the names of the constants defined in each file; the documents only name declarations that exist.
module RubydexRails
  CONSTANT_KINDS = %w[Class Module Constant ConstantAlias].freeze
  CONST_PATH = /\A(?:::)?[A-Z]\w*(?:::[A-Z]\w*)*\z/
  ASSOCIATIONS = %i[has_many has_one belongs_to has_and_belongs_to_many].freeze
  PLURAL_ASSOCIATIONS = %i[has_many has_and_belongs_to_many].freeze
  CLASS_KEYS = %i[class_name class job_class worker].freeze
  BUILTIN_VALIDATIONS = %i[
    absence acceptance comparison confirmation exclusion format inclusion length numericality presence uniqueness
    allow_nil allow_blank if unless on message strict
  ].freeze
  COMPANION_DIRS = %w[policies dashboards serializers decorators presenters].freeze
  COMPANION_SUFFIX = /(Policy|Dashboard|Serializer|Decorator|Presenter)\z/
  VERBS = %i[get post put patch delete match root].freeze
  TEMPLATE = /\.(?:erb|haml|slim)\z/
  RUBY_TEMPLATE = /\.(?:jbuilder|builder|rabl)\z/
  # Rails roots: the app itself and any engine or plugin inside it (engines/billing/app/..., plugins/chat/test/...).
  ROOT = %r{(?:\A|/)}
  VENDORED = %r{(?:\A|/)(?:vendor|node_modules|tmp)/}
  TESTS = %r{(?:\A|/)(?:test|spec)/}

  # Adds the app's Rails conventions to a resolved graph and resolves it again. Returns { rule => [names] }.
  # gem_paths: directories of the app's gems, read only for the constants their classes look up polymorphically.
  #
  # Each rule becomes one document, rails-addon:///RULE. Entry points (routes, migrations, tests...) are written as
  # constant paths, which also keep their namespaces alive. Conditional uses (a subclass's `Result` read through
  # `self.class::Result`, a model's policy, a concern's ClassMethods) count only while their owner is not a candidate,
  # so they are added in rounds until nothing changes, and written inside their owner's body so they do not keep the
  # owner itself alive.
  def self.apply(graph, root, gem_paths: [])
    analyzer = Analyzer.new(graph, root, gem_paths:)
    used = analyzer.entry_points
    used.each { |rule, names| graph.index_source("rails-addon:///#{rule}", names.map { "::#{_1}\n" }.join, "ruby") }
    graph.resolve
    active = Hash.new { |h, k| h[k] = Set.new }
    loop do
      dead = graph.dead_code_candidates.to_set(&:name)
      grown = analyzer.conditional.select do |rule, pairs|
        pairs.count { |name, requires| !requires.all? { dead.include?(_1) } && active[rule].add?(name) }.positive?
      end.keys
      break if grown.empty?

      grown.each { |rule| graph.index_source("rails-addon:///#{rule}", analyzer.scoped(active[rule]), "ruby") }
      graph.resolve
    end
    used.merge(active.transform_values { _1.to_a.sort }) { |_, a, b| (a + b).uniq.sort }
  end

  class Analyzer
    def initialize(graph, root, gem_paths: [])
      @graph = graph
      @gem_paths = gem_paths
      @polymorphic = Hash.new { |h, k| h[k] = Set.new }
      @root = File.expand_path(root)
      @names = Set.new
      @kinds = {}
      @conditional = Hash.new { |h, k| h[k] = {} }
      @by_file = Hash.new { |h, k| h[k] = [] }
      prefix = "file://#{@root}/"
      graph.declarations.each do |decl|
        kind = decl.class.name.split("::").last
        next unless CONSTANT_KINDS.include?(kind)
        next if decl.name.include?("<")

        @names << decl.name
        @kinds[decl.name] = kind
        decl.definitions.each do |definition|
          uri = definition.location.to_display.uri
          @by_file[uri.delete_prefix(prefix)] << [decl.name, kind] if uri.start_with?(prefix)
        end
      end
      load_inflections
    end

    def entry_points
      @entry_points ||= begin
        found = Hash.new { |h, k| h[k] = Set.new }
        @found = found
        path_rules
        ruby_files.each { |rel| scan_ruby(rel) }
        routes
        config_names
        rubocop
        templates
        companions
        boot
        polymorphic
        found.transform_values { _1.to_a.sort }.reject { |_, v| v.empty? }.sort.to_h
      end
    end

    # { rule => [[name, owners]] }: name is used while any of its owners is not a dead code candidate.
    def conditional
      entry_points
      @conditional.transform_values(&:to_a)
    end

    # Ruby that references each name from inside its owner's body, so the owner itself gets no reference.
    def scoped(names)
      names.sort.map do |name|
        *path, last = name.split("::")
        opening = path.each_with_index.map do |segment, i|
          keyword = @kinds[path[0..i].join("::")] == "Module" ? "module" : "class"
          "#{keyword} #{i.zero? ? "::" : ""}#{segment}; "
        end
        "#{opening.join}#{last}#{"; end" * path.size}\n"
      end.join
    end

    private

    def add(rule, name, owners: nil)
      name = name.delete_prefix("::")
      return unless @names.include?(name)

      owners ? (@conditional[rule][name] ||= []).concat(owners).uniq! : @found[rule] << name
    end

    # The first of name, Outer::Inner::name, Outer::name, ... that exists, as Ruby and Active Record look it up.
    def lookup(rule, name, nesting)
      return add(rule, name) if name.start_with?("::")

      candidates = nesting.reverse.map { "#{_1}::#{name}" } << name
      hit = candidates.find { @names.include?(_1) }
      @found[rule] << hit if hit
    end

    def defined_in(pattern, kinds = %w[Class Module])
      @by_file.each do |rel, decls|
        next if rel.match?(VENDORED) || !rel.match?(pattern)

        decls.each { |name, kind| yield name, rel if kinds.include?(kind) }
      end
    end

    def path_rules
      defined_in(%r{#{ROOT}db/(?:[^/]*migrat[^/]*/|seeds)}) { add("migrations", _1) }
      defined_in(%r{#{ROOT}(?:test/(?:.*/)?(?:[^/]+_test|test_[^/]+)|spec/.*_spec)\.rb\z}, %w[Class]) { add("tests", _1) }
      defined_in(%r{#{ROOT}(?:test|spec|lib)/.*_preview\.rb\z}, %w[Class]) { add("mailer_previews", _1) }
      # ApplicationCable::Channel is only a base class; a channel that subclasses it already references it.
      defined_in(%r{#{ROOT}app/channels/}, %w[Class]) { add("channels", _1) unless _1 == "ApplicationCable::Channel" }
      defined_in(%r{#{ROOT}app/mailboxes/}, %w[Class]) { add("mailboxes", _1) }
      defined_in(%r{#{ROOT}lib/generators/}, %w[Class]) { |name, rel| add("generators", name) unless rel.match?(TESTS) }
      return if read_config.match?(/include_all_helpers\s*=\s*false/)

      defined_in(%r{#{ROOT}app/helpers/}, %w[Module]) { add("helpers", _1) }
    end

    def glob(pattern) = Dir.glob(pattern, base: @root).grep_v(VENDORED)

    def read_config
      @read_config ||= Dir.glob("config/**/*.rb", base: @root).map { File.read(File.join(@root, _1)) }.join("\n")
    end

    def ruby_files
      @ruby_files ||= glob("**/{app,lib,config}/**/*.{rb,rake}").reject { _1.match?(%r{#{ROOT}config/routes}) || _1.match?(TESTS) }
    end

    def parse(rel)
      Prism.parse_file(File.join(@root, rel)).value
    rescue StandardError
      nil
    end

    # Associations, validators, class-name strings, T::Enum values: one walk per file.
    def scan_ruby(rel)
      tree = parse(rel) or return
      tree.accept(CodeVisitor.new(self))
    end

    public def found_association(macro, name, options, nesting)
      return if options[:polymorphic] || options[:through]

      if options.key?(:class_name)
        class_name = options[:class_name]
        return class_name.is_a?(String) && class_name.match?(CONST_PATH) ? lookup("associations", class_name, nesting) : nil
      end

      inferred = PLURAL_ASSOCIATIONS.include?(macro) ? name.singularize.camelize : name.camelize
      lookup("associations", inferred, nesting)
    end

    public def found_validator(key, nesting) = lookup("validators", "#{key.camelize}Validator", nesting)
    public def found_class_string(value, nesting) = lookup("class_names", value, nesting)
    public def found_qualified_string(value) = add("class_names", value)
    public def found_enum_value(name) = add("enum_values", name)
    public def found_polymorphic(name, nesting) = (@polymorphic[nesting.last] << name unless nesting.empty?)

    # `self.class::NAME`, `self::NAME` and `const_get(:NAME)` in a class or module read NAME from whichever class the
    # receiver is at runtime: that class or any class that inherits from it or includes it.
    def polymorphic
      gem_scan = GemScan.new(self)
      @gem_paths.each do |dir|
        Dir.glob("**/*.rb", base: dir).each do |rel|
          path = File.join(dir, rel)
          source = File.read(path)
          next unless source.include?("self.class::") || source.include?("self::") || source.include?("const_")

          Prism.parse(source).value.accept(CodeVisitor.new(gem_scan))
        rescue StandardError
          nil
        end
      end
      @polymorphic.each do |namespace, names|
        declaration = @graph[namespace] or next
        next unless declaration.respond_to?(:descendants)

        declaration.descendants.each do |descendant|
          names.each { add("polymorphic", "#{descendant.name}::#{_1}", owners: [descendant.name]) }
        end
      end
    end

    def routes
      glob("**/config/routes.rb").each { |rel| parse_routes(rel, []) }
    end

    public def parse_routes(rel, modules)
      tree = parse(rel) or return
      tree.accept(RoutesVisitor.new(self, rel, modules))
    end

    public def found_controller(path) = add("routes", "#{path.camelize}Controller")
    public def routes_file(from, name) = from.sub(%r{config/routes(?:/.*)?\.rb\z}, "config/routes/#{name}.rb")

    def config_names
      glob("**/config/**/*.{yml,yaml}").each do |rel|
        File.read(File.join(@root, rel)).scan(/^\s*["']?(?:class|job_class|class_name|worker)["']?\s*:\s*["']?((?:::)?[A-Z][\w:]*)/) do |(name)|
          add("config_names", name)
        end
      end
    end

    def rubocop
      glob("**/.rubocop*.yml").each do |rel|
        File.read(File.join(@root, rel)).scan(%r{^["']?([A-Z]\w*)/([A-Z]\w*)["']?\s*:}) do |dept, cop|
          add("rubocop", "RuboCop::Cop::#{dept}::#{cop}")
        end
      end
    end

    # Constants named in view code. Templates are not indexed by rubydex, so these reads are otherwise invisible.
    def templates
      glob("**/app/**/*.{erb,haml,slim,jbuilder,builder,rabl}").each do |rel|
        path = File.join(@root, rel)
        next unless File.file?(path)

        source = File.read(path).scrub
        code =
          if rel.match?(RUBY_TEMPLATE) then source
          elsif rel.end_with?(".erb") then source.scan(/<%(?!#)=?(.*?)-?%>/m).join("\n")
          else
            lines = source.each_line.map(&:lstrip)
            lines.filter_map { _1[/\A(?:!=|&=|[=\-~])(.*)/m, 1] }.join("\n") + "\n" + source.scan(/#\{([^}]*)\}/).join("\n")
          end
        constants(code).each { add("templates", _1) }
      end
    end

    # Constant paths in Ruby code, from Prism's lexer: words in strings and comments are not constants, but code in
    # string interpolation is. The lexer tolerates the partial Ruby that template tags hold.
    def constants(code)
      paths = []
      current = nil
      Prism.lex(code).value.each do |token, _|
        case token.type
        when :CONSTANT
          current = current&.end_with?("::") ? current + token.value : token.value
        when :COLON_COLON, :UCOLON_COLON
          current = current ? current + "::" : "::"
        else
          paths << current if current
          current = nil
        end
      end
      paths << current if current
      paths.map { _1.chomp("::") }.reject { _1.empty? || _1 == "::" }
    end

    public def isolated?(namespace)
      @isolated ||= ruby_files.flat_map { File.read(File.join(@root, _1)).scan(/isolate_namespace\s+((?:::)?[A-Z][\w:]*)/) }.flatten
      @isolated.include?(namespace)
    end

    # A policy, dashboard, serializer, decorator or presenter is looked up from the model or controller it is named after.
    def companions
      defined_in(%r{#{ROOT}app/(?:#{COMPANION_DIRS.join("|")})/}, %w[Class]) do |name|
        base = name.sub(COMPANION_SUFFIX, "")
        next if base == name
        next unless @names.include?(base) || @names.include?("#{base}Controller")

        owners = [base, "#{base}Controller", "#{base.pluralize}Controller"].select { @names.include?(_1) }
        add("companions", name, owners:)
        add("companions", "#{name}::Scope", owners: [name])
      end
    end

    # Constants Rails reads while booting: the application class, APP_PATH, and Concern ClassMethods.
    def boot
      defined_in(%r{\Aconfig/application\.rb\z}, %w[Class]) { add("boot", _1) }
      add("boot", "APP_PATH")
      concerns = Set.new
      @by_file.each do |rel, decls|
        next unless File.file?(File.join(@root, rel)) && File.read(File.join(@root, rel)).include?("ActiveSupport::Concern")

        decls.each { |name, _| concerns << name }
      end
      concerns.each { add("concerns", "#{_1}::ClassMethods", owners: [_1]) }
    end

    def load_inflections
      path = File.join(@root, "config/initializers/inflections.rb")
      return unless File.file?(path)

      Prism.parse_file(path).value.accept(InflectionsVisitor.new)
    end
  end

  # Gem code counts only for polymorphic lookups: a gem's associations or strings say nothing about the app.
  class GemScan
    def initialize(analyzer) = @analyzer = analyzer
    def found_polymorphic(name, nesting) = @analyzer.found_polymorphic(name, nesting)
    def found_association(*) = nil
    def found_validator(*) = nil
    def found_class_string(*) = nil
    def found_qualified_string(*) = nil
    def found_enum_value(*) = nil
  end

  # The app's literal inflection rules (acronym, irregular, plural, singular, uncountable), applied without running the file.
  class InflectionsVisitor < Prism::Visitor
    def visit_call_node(node)
      args = node.arguments&.arguments&.map { |arg| arg.respond_to?(:unescaped) ? arg.unescaped : nil } || []
      if %i[acronym irregular plural singular uncountable human].include?(node.name) && args.any? && args.all?(String)
        ActiveSupport::Inflector.inflections(:en).public_send(node.name, *args) unless node.name == :plural || node.name == :singular
      end
      super
    end
  end

  class CodeVisitor < Prism::Visitor
    def initialize(analyzer)
      super()
      @analyzer = analyzer
      @nesting = []
      @enum = false
    end

    def visit_class_node(node)
      enter(node) do
        enum = @enum
        @enum = node.superclass&.slice == "T::Enum"
        super
        @enum = enum
      end
    end

    def visit_module_node(node) = enter(node) { super }

    def visit_constant_write_node(node)
      @analyzer.found_enum_value(qualify(node.name.to_s)) if @in_enums
      super
    end

    def visit_call_node(node)
      args = node.arguments&.arguments || []
      options = keywords(args)
      if node.receiver.nil? && ASSOCIATIONS.include?(node.name) && args.first.is_a?(Prism::SymbolNode)
        values = options.transform_values { string(_1) || true }
        @analyzer.found_association(node.name, args.first.unescaped, values, @nesting)
      elsif node.receiver.nil? && node.name == :validates
        options.each_key { @analyzer.found_validator(_1.to_s, @nesting) unless BUILTIN_VALIDATIONS.include?(_1) }
      elsif %i[constantize safe_constantize].include?(node.name) && (value = string(node.receiver))
        @analyzer.found_class_string(value, @nesting) if value.match?(CONST_PATH)
      elsif %i[const_get const_defined? const_source_location].include?(node.name) && (value = string(args.first))
        if value.match?(/\A[A-Z]\w*\z/) && polymorphic_receiver?(node.receiver)
          @analyzer.found_polymorphic(value, @nesting)
        elsif node.name == :const_get && value.match?(CONST_PATH)
          @analyzer.found_class_string(value, @nesting)
        end
      end
      if @enum && node.name == :enums && node.block
        @in_enums = true
        super
        @in_enums = false
      else
        super
      end
    end

    def visit_constant_path_node(node)
      parent = node.parent
      if parent.is_a?(Prism::SelfNode) || (parent.is_a?(Prism::CallNode) && parent.name == :class && self_or_nil?(parent.receiver))
        @analyzer.found_polymorphic(node.name.to_s, @nesting)
      end
      super
    end

    def visit_assoc_node(node)
      key = node.key.is_a?(Prism::SymbolNode) ? node.key.unescaped.to_sym : nil
      value = string(node.value)
      @analyzer.found_class_string(value, @nesting) if CLASS_KEYS.include?(key) && value&.match?(CONST_PATH)
      super
    end

    def visit_string_node(node)
      value = node.unescaped
      @analyzer.found_qualified_string(value) if value.include?("::") && value.match?(CONST_PATH)
      super
    end

    private

    def enter(node)
      path = node.constant_path.slice.delete_prefix("::")
      @nesting.push(@nesting.empty? || node.constant_path.slice.start_with?("::") ? path : "#{@nesting.last}::#{path}")
      yield
    ensure
      @nesting.pop
    end

    def self_or_nil?(node) = node.nil? || node.is_a?(Prism::SelfNode)

    def polymorphic_receiver?(node)
      self_or_nil?(node) || (node.is_a?(Prism::CallNode) && node.name == :class && self_or_nil?(node.receiver))
    end

    def qualify(name) = @nesting.empty? ? name : "#{@nesting.last}::#{name}"

    def keywords(args)
      hash = args.last
      return {} unless hash.is_a?(Prism::KeywordHashNode) || hash.is_a?(Prism::HashNode)

      hash.elements.filter_map { |e| [e.key.unescaped.to_sym, e.value] if e.is_a?(Prism::AssocNode) && e.key.is_a?(Prism::SymbolNode) }.to_h
    end

    def string(node) = node.is_a?(Prism::StringNode) || node.is_a?(Prism::SymbolNode) ? node.unescaped : nil
  end

  # Controllers named by routes: resources, resource, namespace, scope module:, controller, "a#b" targets, devise_for controllers:.
  class RoutesVisitor < Prism::Visitor
    def initialize(analyzer, rel, modules)
      super()
      @analyzer = analyzer
      @rel = rel
      @modules = modules.dup
    end

    def visit_call_node(node)
      args = node.arguments&.arguments || []
      options = keywords(args)
      push = []
      case node.name
      when :namespace
        segment = options.key?(:module) ? text(options[:module]) : text(args.first)
        push << segment if segment
      when :scope
        push << text(options[:module]) if text(options[:module])
      when :resources, :resource
        mod = text(options[:module])
        args.each do |arg|
          name = text(arg) or next
          controller = text(options[:controller]) || (node.name == :resource ? name.pluralize : name)
          controller(controller, mod)
        end
        push << mod if mod
      when :controller
        controller(text(args.first)) if text(args.first)
      when *VERBS
        args.each { target(text(_1)) }
        args.grep(Prism::KeywordHashNode).each do |hash|
          hash.elements.each { |e| target(text(e.value)) if e.is_a?(Prism::AssocNode) && !e.key.is_a?(Prism::SymbolNode) }
        end
        target(text(options[:to]))
      when :devise_for
        if (map = options[:controllers]).is_a?(Prism::HashNode)
          map.elements.each { |e| controller(text(e.value)) if e.is_a?(Prism::AssocNode) && text(e.value) }
        end
      when :draw
        engine = node.receiver&.slice&.[](/\A(?:::)?([A-Z][\w:]*)::Engine\.routes\z/, 1)
        push << engine.underscore if engine && @analyzer.isolated?(engine)
        @analyzer.parse_routes(@analyzer.routes_file(@rel, text(args.first)), @modules) if text(args.first)
      end
      controller(text(options[:controller])) if text(options[:controller]) && !%i[resources resource].include?(node.name)

      @modules.concat(push)
      super
      @modules.pop(push.size)
    end

    private

    def target(value)
      return unless value&.match?(%r{\A/?[\w/]+#\w+[!?]?\z})

      controller(value.split("#").first)
    end

    def controller(name, mod = nil)
      return if name.nil? || name.empty?

      path = name.start_with?("/") ? name.delete_prefix("/") : [*@modules, mod, name].compact.join("/")
      @analyzer.found_controller(path)
    end

    def keywords(args)
      hash = args.last
      return {} unless hash.is_a?(Prism::KeywordHashNode)

      hash.elements.filter_map { |e| [e.key.unescaped.to_sym, e.value] if e.is_a?(Prism::AssocNode) && e.key.is_a?(Prism::SymbolNode) }.to_h
    end

    def text(node) = node.is_a?(Prism::StringNode) || node.is_a?(Prism::SymbolNode) ? node.unescaped : nil
  end
end
