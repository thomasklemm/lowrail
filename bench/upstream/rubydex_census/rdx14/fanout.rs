use rubydex::{indexing::{IndexerBackend,LanguageId,build_local_graph},model::{graph::{Graph,Unit},ids::DeclarationId},resolution::Resolver};
fn index(g:&mut Graph,uri:&str,s:&str){g.consume_document_changes(build_local_graph(uri.into(),s,&if uri.ends_with(".rbs"){LanguageId::Rbs}else{LanguageId::Ruby},IndexerBackend::RubyIndexer));}
fn main(){
 for n in [16,1000] {
  for (alias,target,uri) in [("X = Object", "Object","file:///alias.rb"),("X = Base", "Base","file:///alias.rb"),("class X = Base", "Base","file:///alias.rbs"),("X = Other","Other","file:///alias.rb")] {
   for inherited in [false,true]{
    let mut g=Graph::new();
    let mut s=String::from("class Base; end; class Other; end;\n");
    for i in 0..n {s+=&format!("class Leaf{i} < Base; def unrelated; end; end\n");}
    index(&mut g,"file:///leaves.rb",&s);index(&mut g,uri,&format!("{alias}\n"));
    if inherited {index(&mut g,"file:///use.rb","class Consumer < X; end; class Indirect < Consumer; end");}
    Resolver::new(&mut g).resolve();
    let before=g.take_pending_work();
    let d=&g.declarations()[&DeclarationId::from(target)];
    let descendants=d.as_namespace().unwrap().descendants().len();
    index(&mut g,uri,&format!("{alias}\n# unrelated edit\n"));
    let pending=g.take_pending_work();
    let mut names:Vec<_>=pending.iter().filter_map(|u|if let Unit::Ancestors(id)=u {Some(g.declarations()[id].name())}else{None}).collect(); names.sort();names.dedup();
    println!("{n} {alias} user={inherited} initial={} desc={descendants} after={} ns={} leaves={} consumer={}",before.len(),pending.len(),names.len(), names.iter().filter(|s|s.starts_with("Leaf")).count(),names.contains(&"Consumer"));
   }
  }
 }
}
