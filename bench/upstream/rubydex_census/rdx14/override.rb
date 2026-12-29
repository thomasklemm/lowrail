require 'rubydex'
def index(g,f,s)
  g.index_source("file:///#{f}",s, f.end_with?('.rbs') ? 'rbs' : 'ruby')
end
def fresh(files)
  g=Rubydex::Graph.new
  files.each{|f,s|index(g,f,s)}
  g.resolve
  g
end
def snapshot(g)
  m=g['Mutex']
  [m&.class&.name, m.respond_to?(:target) ? m.target&.name : nil, g.declarations.map(&:name).grep(/#x\(\)/),g['Child']&.ancestors&.map(&:name)&.at(1)]
end
core="class Thread\n class Mutex\n end\nend\nclass Mutex = Thread::Mutex\n"
['Mutex = Custom', '::Mutex = Custom', 'Object::Mutex = Custom', 'class Object; Mutex = ::Custom; end', 'class Object::Mutex; def x; end; end', 'class ::Mutex; def x; end; end', 'class Mutex; def x; end; end'].each do |src|
  files={'a.rbs'=>core,'use.rb'=>'class Child < Mutex; end'}
  g=fresh(files)
  index(g,'m.rb',files['m.rb']="class Custom; end; #{src}")
  g.resolve
  a=snapshot(g); b=snapshot(fresh(files))
  g.delete_document('file:///m.rb');g.resolve
  p [src,'fresh',b,'add',a==b ? '=' : a,'delete',snapshot(g)]
end
