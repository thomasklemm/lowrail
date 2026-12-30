use rubydex::{indexing::{IndexerBackend,LanguageId,build_local_graph}, integrity::check_integrity,model::graph::Graph,resolution::Resolver};
fn check(s:&str,b:IndexerBackend) -> String {
    let l=build_local_graph("file:///input.rb".into(),s,&LanguageId::Ruby,b);
    let mut rows=Vec::new();
    macro_rules! add {($map:expr)=>{for (k,v) in $map {rows.push(format!("{}={:?}",k.get(),v))}}}
    add!(l.definitions());add!(l.constant_references());add!(l.method_references());add!(l.names());add!(l.strings());add!(l.name_dependents());
    rows.push(format!("{:?}{:?}{:?}",l.document().definitions(),l.document().method_references(),l.document().constant_references()));
    let mut display=Vec::new();
    for r in l.method_references().values(){ display.push(format!("{}@{}:{:?}",l.strings()[r.str()].as_str(),r.offset().start(),r.receiver().map(|n|n.get()))); }
    for r in l.constant_references().values(){display.push(format!("{}@{}",l.strings()[l.names()[r.name_id()].str()].as_str(),r.offset().start()));}
    display.sort();
    let mut g=Graph::new();g.consume_document_changes(l);Resolver::new(&mut g).resolve();
    for e in check_integrity(&g) {rows.push(format!("integrity={e}"));}
    for (id,d) in g.declarations(){rows.push(format!("decl {} {} {:?} {} {:?}",d.kind(),d.name(),d.definitions(),d.reference_count(),g.alias_targets(id)));}
    add!(g.names());
    let mut diags=Vec::new();for d in g.documents().values().flat_map(|d|d.diagnostics()) {
        let r=format!("{:?}:{}-{}:{}",d.rule(),d.offset().start(),d.offset().end(),d.message());
        if r.starts_with("DynamicConstantReference:"){diags.push(r)}else{rows.push(r)}
    }
    rows.sort();
    format!("{}\t{}\t{:?}",diags.join("|"),display.join(" "),rows)
}
fn main(){
    let mut samples=vec!["foo(Bar)::Baz.qux".to_owned(),"A = foo::Bar".into(),"A = B = foo::Bar::Baz".into()];
    for root in ["foo", "self", "foo(Bar)", "(foo(Bar))", "foo(Bar) { Inner }", "@obj", "(Left || Right)", "const_get(:Thing)","foo(Bar)::X.singleton_class", "::Top", "Top"] {
        for suffix in ["::Baz","::Foo::Baz","::Foo::Deep::Baz"] {
            let path=format!("{root}{suffix}");
            for pat in ["~.qux","~.qux(Outer) { Body }","~.singleton_class.qux", "~.singleton_class.singleton_class.qux", "~&.qux", "~::qux", "~.()", "~.new(Outer)","~.sig { Outer }", "~.include Outer", "~.private_constant :C", "~.alias_method :x, :y", "~.singleton_class.alias_method :x, :y", "~.attr_reader :x", "~.qux = Outer", "~.qux += Outer", "~.qux ||= Outer", "~.qux &&= Outer", "~.qux, Other.x = Outer, Inner", "~[Outer] += Inner", "~ && Outer", "~ || Outer", "~ and Outer", "~ or Outer", "~ < Outer", "~.singleton_class < Outer", "~.singleton_class && Outer", "~.singleton_class.foo ||= Outer", "~.singleton_class.foo, A = Outer, Inner", "~.singleton_class.sig", "~.singleton_class.new", "A = ~", "A ||= ~", "A &&= ~", "A += ~", "::A = ~", "Top::A = ~", "Top::A ||= ~", "A = B = ~", "A ||= Top::B = ~", "A = Top::B ||= ~", "A = B = C ||= D = ~", "A = foo::Bar = ~", "A = foo::Bar ||= ~", "A = ~.new(Arg) { X=Body }", "A = Class.new(~) { X = Body }", "A = ~.singleton_class", "A, B = ~, Other", "class Child < ~; end", "class << ~; def x; end; end", "helper(~, Other)", "~.a(~).b", "~.qux += ~", "if ~; C=Other; end", "def run; ~.qux; end", "~.qux(Outer,", "~.qux =", "A = ~::", "~.", "~::", "~.singleton_class."] {
                samples.push(pat.replace('~',&path));
            }
        }
    }
    for (i,s) in samples.iter().enumerate(){ for (label,b) in [("I",IndexerBackend::RubyIndexer),("B",IndexerBackend::OperationBuilder)] {
        let out=std::panic::catch_unwind(||check(s,b)).unwrap_or_else(|_|"\t\tpanic".to_owned());
        println!("{i}\t{label}\t{s}\t{out}");
    }}
}
