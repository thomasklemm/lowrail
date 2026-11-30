# frozen_string_literal: true
#   ruby -I RUBYDEX/lib self_mixin.rb

# Is a module referenced when it is mixed in with an explicit self receiver?
require "rubydex"
CASES = {
  "class body, no receiver" => "module M; end\nclass C; prepend M; end\n",
  "class body, self.prepend" => "module M; end\nclass C; self.prepend M; end\n",
  "class body, self.include" => "module M; end\nclass C; self.include M; end\n",
  "block, prepend" => "module M; end\nActiveSupport.on_load(:x) { prepend M }\n",
  "block, self.prepend" => "module M; end\nActiveSupport.on_load(:x) { self.prepend M }\n",
  "class_eval, self.include" => "module M; end\nclass C; end\nC.class_eval { self.include M }\n",
  "C.include M" => "module M; end\nclass C; end\nC.include M\n",
}
CASES.each do |label, src|
  g = Rubydex::Graph.new
  g.index_source("file:///a.rb", src, "ruby"); g.resolve
  anc = g["C"]&.ancestors&.map(&:name)&.include?("M")
  puts "#{label.ljust(26)} refs=#{g["M"].references.count} dead=#{g.dead_code_candidates.map(&:name).include?("M")} C<M=#{anc.inspect}"
end
