use rubydex::{indexing::{IndexerBackend,LanguageId,build_local_graph},integrity::check_integrity,model::{declaration::Ancestor,graph::Graph,name::NameRef,ids::DeclarationId},resolution::Resolver};
use std::collections::BTreeSet;
type Snap=BTreeSet<String>;
fn snap(g:&Graph)->Snap {
    let name=|id:&DeclarationId|g.declarations().get(id).map_or("MISSING", |v|v.name());
    let mut out=Snap::new();
    for e in check_integrity(g){out.insert(format!("error {e}"));}
    for (id,d) in g.declarations(){
        if d.definitions().is_empty() && d.reference_count()==0 {continue;}
        let mut defs:Vec<_>=d.definitions().iter().map(|v|v.get()).collect();defs.sort();
        let targets=g.alias_targets(id).unwrap_or_default().iter().map(name).collect::<Vec<_>>();
        let anc=d.as_namespace().map(|n|n.ancestors().iter().map(|a|match a {Ancestor::Partial(_)=>"?",Ancestor::Complete(x)=>name(x)}).collect::<Vec<_>>()).unwrap_or_default();
        out.insert(format!("{} {} {defs:?} {targets:?} {anc:?} refs={}",d.kind(),d.name(),d.reference_count()));
    }
    for (id,r) in g.constant_references(){
        let n=match &g.names()[r.name_id()]{NameRef::Resolved(v)=>name(v.declaration_id()),_=>"?"};
        out.insert(format!("ref {} {} -> {n}",id.get(),g.strings()[g.names()[r.name_id()].str()].as_str()));
    }
    for doc in g.documents().values(){for diag in doc.diagnostics(){out.insert(format!("{} {:?} {} {}",doc.uri(),diag.rule(),diag.offset().start(),diag.message()));}}
    out
}
fn add(g:&mut Graph,uri:&str,s:&str){if s.is_empty(){g.delete_document(uri);}else{g.consume_document_changes(build_local_graph(uri.into(),s,&if uri.ends_with(".rbs"){LanguageId::Rbs}else{LanguageId::Ruby},IndexerBackend::RubyIndexer));}}
fn fresh(files:&[(&str,&str)],rev:bool)->Graph {let mut g=Graph::new(); for i in 0..files.len(){let (u,s)=files[if rev {files.len()-i-1}else{i}];add(&mut g,u,s)}Resolver::new(&mut g).resolve();g}
fn test(case:usize,uri:&str,rb:&str,consumer:&str){
    let core="class Thread\n  class Mutex\n    LIMIT: Integer\n  end\n  class Queue\n    LIMIT: Integer\n  end\nend\nmodule Psych\n  LIMIT: Integer\nend\n";
    let alias="class Mutex = Thread::Mutex\nclass Queue = Thread::Queue\nmodule YAML = Psych\n";
    let other="class Mutex = Thread::Queue\nclass Queue = Thread::Mutex\nmodule YAML = Psych\n";
    let mut files=[("file:///core.rbs",core),(uri,alias),("file:///m.rb",rb),("file:///use.rb",consumer)];
    let mut g=fresh(&files,false);
    let base=snap(&g);
    if base!=snap(&fresh(&files,true)){println!("insertion-order {case} {uri}");}
    if uri.ends_with("a.rbs") {let mut f=files;f[1].0="file:///z.rbs";let norm=|rows:Snap|rows.iter().filter(|x|!x.starts_with("ref ")).map(|x|x.split('[').next().unwrap().to_string()+x.split(']').skip(1).collect::<Vec<_>>().join("]").as_str()).collect::<Snap>();let a=norm(base.clone());let b=norm(snap(&fresh(&f,false))); if a!=b{println!("uri-order {case}: {:?}",a.symmetric_difference(&b).collect::<Vec<_>>());}}
    for (idx,src,tag) in [(1,"","no-alias"),(1,alias,"restore-alias"),(1,other,"edit-alias"),(1,alias,"revert-alias"),(2,"","no-reopening"),(2,rb,"restore-reopening"),(2,"class Mutex; def edited; end; end","edit-reopening"),(2,rb,"revert-reopening"),(0,"","no-core"),(0,core,"restore-core")] {
        files[idx].1=src; add(&mut g,files[idx].0,src);Resolver::new(&mut g).resolve();
        let a=snap(&g);let b=snap(&fresh(&files,false));
        if a!=b {println!("diff {case} {uri} {tag} only-inc={:?} only-fresh={:?}",a.difference(&b).collect::<Vec<_>>(),b.difference(&a).collect::<Vec<_>>());}
    }
}
fn main(){for (i,rb) in ["","class Mutex; def x; end; end","class Queue; def self.y; @x ||= 1; end; end", "module YAML; def self.xyz; end; end", "class Mutex; K=1; def self.a; end; alias_method :b, :a; end", "class << Mutex; def z; end; end", "Mutex = Other; class Other; LIMIT = 1; end", "Mutex = 42", "module A; class Mutex; end; Mutex.new; end", "class Mutex::Inner; def test; end; end", "Mutex::K = 1", "YAML = Psych", "class Mutex < Thread::Mutex; end", "class Mutex; class Inner; end; end", "class Mutex; def self.x; @x=1; end; @@a=2; end", "class Other; LIMIT=1; end; Queue = Other; module YAML; VALUE=1; end"].iter().enumerate(){
    for uri in ["file:///a.rbs","file:///z.rbs"] {for (j,consumer) in ["Mutex.new; Queue.new; YAML.load", "class Kid < Mutex; end; class Job < Queue; end; class Parse; include YAML; end; p Mutex::LIMIT; p Queue::LIMIT; p YAML::LIMIT; p Mutex::K"].iter().enumerate(){
        let case=2*i+j; eprintln!("{case} {uri} {rb}");if std::panic::catch_unwind(||test(case,uri,rb,consumer)).is_err(){println!("panic {case} {uri}");}
    }}
}}
