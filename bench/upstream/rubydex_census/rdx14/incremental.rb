require 'rubydex'
def graph(files)
  g=Rubydex::Graph.new
  files.each{|f,s| g.index_source("file:///#{f}",s, f.end_with?('.rbs') ? 'rbs' : 'ruby')}
  g.resolve
  g
end
def snapshot(g)
  m=g['Mutex']
  [m&.class&.name, m.respond_to?(:target) ? m.target&.name : nil, g.declarations.map(&:name).grep(/#x\(\)/),g['Child']&.ancestors&.map(&:name)]
end
def report(label,g,files)
  a=snapshot(g);b=snapshot(graph(files)); p [label,a,a==b ? '=' : b]
end
core="class Thread\n  class Mutex\n  end\n  class Queue\n  end\nend\n"
%w[rbs rb].each do |ext|
  ali=ext=='rbs' ? "class Mutex = Thread::Mutex\n" : "Mutex = Thread::Mutex\n"
  file="a.#{ext}"
  lang=ext=='rbs' ? 'rbs' : 'ruby'
  files={'core.rbs'=>core, file=>ali, 'use.rb'=>'class Child < Mutex; end'}
  g=graph(files);report("#{ext} initial",g,files)
  g.index_source("file:///#{file}",files[file]=ali.sub('Thread::Mutex','Thread::Queue'),lang);g.resolve;report("#{ext} change",g,files)
  files.delete(file);g.delete_document("file:///#{file}");g.resolve;report("#{ext} delete",g,files)
  g.index_source("file:///#{file}",files[file]=ali,lang);g.resolve;report("#{ext} re-add",g,files)
  %w[a z].each do |name|
    file="#{name}.#{ext}"
    files={'core.rbs'=>core,file=>ali,'m.rb'=>'class Mutex; def x; end; end'}
    g=graph(files);report("#{file} reopening",g,files)
    files.delete(file);g.delete_document("file:///#{file}");g.resolve;report("#{file} remove alias",g,files)
    g.index_source("file:///#{file}",files[file]=ali,lang);g.resolve;report("#{file} re-add alias",g,files)
    g=graph(files);files.delete('m.rb');g.delete_document('file:///m.rb');g.resolve;report("#{file} remove reopening",g,files)
    g.index_source('file:///m.rb',files['m.rb']='class Mutex; def x; end; end','ruby');g.resolve;report("#{file} re-add reopening",g,files)
  end
end
