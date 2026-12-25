# Is Prism loaded after a SyntaxError is raised, rescued and its message read?
src = ["o = Object.new.tap{ def o.render;", "'MEH'", "}"].join("\n")
a = defined?(Prism).inspect
begin; eval(src); rescue SyntaxError => e; end
b = defined?(Prism).inspect
e.message
c = defined?(Prism).inspect
e.detailed_message rescue nil
d = defined?(Prism).inspect
puts "#{RUBY_DESCRIPTION[0, 32]}: start=#{a} after_eval=#{b} after_message=#{c} after_detailed_message=#{d} syntax_suggest=#{defined?(SyntaxSuggest).inspect}"
