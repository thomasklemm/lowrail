require 'rubydex'
%w[Custom Alias Missing].each do |t|
  g=Rubydex::Graph.new
  g.index_source('file:///a.rbs', "class Thread\n class Mutex\n LIMIT: Integer\n end\nend\nclass Mutex = Thread::Mutex\n", 'rbs')
  g.index_source('file:///m.rb', "class Custom; end; Alias = Custom; Mutex = #{t}; class Child < Mutex; end; p Mutex::LIMIT", 'ruby')
  g.resolve
  p [t,g['Mutex'].target&.name,g['Child'].ancestors.map(&:name),g['Thread::Mutex::LIMIT'].references.count]
end
