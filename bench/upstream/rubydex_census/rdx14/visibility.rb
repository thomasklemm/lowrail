require 'rubydex'
def snapshot(g)
  g.resolve
  m = g['Mutex']
  [m&.class&.name, m&.visibility, m.respond_to?(:target) ? m.target&.name : nil, g['Child']&.ancestors&.map(&:name)&.at(1),g.diagnostics.map(&:message)]
end
%w[private_constant public_constant].each do |vis|
  ['Object.', 'class Object; '].each do |receiver|
    %w[rbs ruby].each do |lang|
      g=Rubydex::Graph.new
      g.index_source('file:///a.rbs',"class Thread\n  class Mutex\n  end\nend\n" + (lang=='rbs' ? "class Mutex = Thread::Mutex\n" : ''),'rbs')
      g.index_source('file:///a.rb',"Mutex = Thread::Mutex\n",'ruby') if lang=='ruby'
      source="#{receiver}#{vis} :Mutex#{'; end' unless receiver.end_with?('.')}"
      g.index_source('file:///v.rb',source,'ruby')
      g.index_source('file:///c.rb', 'class Child < Mutex; end', 'ruby')
      init=snapshot(g)
      g.index_source('file:///c.rb','class Child < Mutex; end; # edit', 'ruby')
      edit=snapshot(g)
      g.index_source('file:///r.rb','class Custom; end; Mutex = Custom','ruby')
      add=snapshot(g)
      g.delete_document('file:///r.rb')
      del=snapshot(g)
      p [source, lang, init,edit, add,del]
    end
  end
end
