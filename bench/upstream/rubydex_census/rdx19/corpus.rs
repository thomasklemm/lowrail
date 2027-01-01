// usage: corpus DIR [dump-file]: prints resolution seconds and counts
use rubydex::{indexing::{self, IndexerBackend}, listing, model::graph::Graph, resolution::Resolver};
#[inline(never)]
#[unsafe(no_mangle)]
pub fn do_resolve(graph: &mut Graph) { Resolver::new(graph).resolve(); }
fn main() {
    let a: Vec<String> = std::env::args().collect();
    let mut graph = Graph::new();
    let (files, _) = listing::collect_file_paths(vec![a[1].clone()], &graph.excluded_patterns());
    let nfiles = files.len();
    indexing::index_files(&mut graph, files, IndexerBackend::RubyIndexer);
    let t = std::time::Instant::now();
    do_resolve(&mut graph);
    let s = t.elapsed().as_secs_f64();
    let refs = graph.constant_references();
    let unresolved = refs.values().filter(|r| graph.name_id_to_declaration_id(*r.name_id()).is_none()).count();
    let dead = rubydex::query::dead_code_candidates(&graph);
    println!("{s:.4} files={nfiles} refs={} unresolved={unresolved} decls={} dead={}", refs.len(), graph.declarations().len(), dead.len());
    if let Some(p) = a.get(2) {
        let mut l: Vec<String> = refs.values().map(|r| format!("ref {}:{} {} -> {}", graph.documents()[&r.uri_id()].uri(), r.offset().start(), graph.strings()[graph.names()[r.name_id()].str()].as_str(), graph.name_id_to_declaration_id(*r.name_id()).map_or("?", |d| graph.declarations()[d].name()))).collect();
        l.extend(graph.declarations().values().map(|d| format!("decl {} {} {:?}", d.name(), d.kind(), d.as_namespace().map(|n| n.ancestors().iter().count()))));
        l.extend(dead.iter().map(|d| format!("dead {}", graph.declarations()[d].name())));
        l.sort();
        std::fs::write(p, l.join("\n")).unwrap();
    }
}
