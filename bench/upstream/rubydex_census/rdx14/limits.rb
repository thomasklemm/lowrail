require 'rubydex'
def add(g,f,s,lang='ruby') = g.index_source("file:///#{f}",s,lang)
def probe(g)
  g.resolve
  d = g['Lock']
  [d&.class&.name, d.respond_to?(:target) ? d.target&.name : nil,g['Child']&.ancestors&.map(&:name)&.at(1),g['Base::VALUE']&.references&.count]
end
%w[rbs ruby].each do |lang|
  %w[a z].each do |f|
    mk=lambda do |app|
      g=Rubydex::Graph.new
      add(g, 'core.rb', 'class Base; VALUE = 1; end; class Custom; end')
      add(g, "#{f}.#{lang == 'rbs' ? 'rbs' : 'rb'}",lang=='rbs' ? "class Lock = Base\n" : "Lock = Base\n",lang)
      add(g,'m.rb',app) if app
      add(g,'use.rb','class Child < Lock;end; p Lock::VALUE')
      g
    end
    g=mk.call('class Lock;end')
    before=probe(g); g.delete_document('file:///m.rb');after=probe(g)
    p [lang,f,'class-deleted',before,after,probe(mk.call(nil))]
    g=mk.call('Lock = Custom');p [lang,f,'simple',probe(g)]
    g=mk.call('Middle = Custom; Lock = Middle');p [lang,f,'chain',probe(g)]
    g=mk.call(nil);probe(g);add(g,'m.rb','class Lock;end');p [lang,f,'add-late',probe(g)]
  end
end
