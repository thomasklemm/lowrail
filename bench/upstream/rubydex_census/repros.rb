# frozen_string_literal: true
#   ruby -I RUBYDEX/lib repros.rb   (prints references and dead-code status for the #1117 and RDX6 cases)

# Where Top is referenced from, for both file orders, plus a constant only read through the bare lookup.
require "rubydex"
def refs(files, probe)
  g = Rubydex::Graph.new
  files.each { |uri, src| g.index_source(uri, src, "ruby") }
  g.resolve
  d = g[probe]
  locs = d ? d.references.map { |r| l = r.location.to_display; "#{l.uri.sub('file:///', '')}:#{l.start_line}" } : []
  [locs, g.dead_code_candidates.map(&:name).include?(probe)]
end
a = "module Top::X; end\n"; b = "module A::B::C\n  Top\nend\n"
p ab: refs({"file:///a.rb" => a, "file:///b.rb" => b}, "Top")
p ba: refs({"file:///b.rb" => b, "file:///a.rb" => a}, "Top")
p control: refs({"file:///a.rb" => a, "file:///b.rb" => "module A::B\n  Top\nend\n"}, "Top")
a2 = "module Top::X; end\nmodule Top; Y = 1; end\n"; b2 = "module A::B::C\n  Top::Y\nend\n"
p only_y: refs({"file:///a.rb" => a2, "file:///b.rb" => b2}, "Top::Y")
p only_y_control: refs({"file:///a.rb" => a2, "file:///b.rb" => "module A::B\n  Top::Y\nend\n"}, "Top::Y")
a3 = "module Top::X\n  Z = 1\nend\n"
p z: refs({"file:///a.rb" => a3, "file:///b.rb" => "module A::B::C\n  Top::X::Z\nend\n"}, "Top::X::Z")
p z_control: refs({"file:///a.rb" => a3, "file:///b.rb" => "module A::B\n  Top::X::Z\nend\n"}, "Top::X::Z")
