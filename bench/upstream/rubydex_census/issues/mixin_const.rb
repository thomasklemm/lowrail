require "rubydex"
src = <<~RUBY
  module A
    module M
      X = 25
    end
  end

  class C
    include A::M

    def f = X
  end

  X = 1000
RUBY
g = Rubydex::Graph.new
g.index_source("file:///a.rb", src, "ruby"); g.resolve
g.constant_references.each do |r|
  l = r.location.to_display
  next unless l.start_line == 10
  puts "X at 10:#{l.start_column} -> #{r.respond_to?(:declaration) ? r.declaration.name : "unresolved"}"
end
