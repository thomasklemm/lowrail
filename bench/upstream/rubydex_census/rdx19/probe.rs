// usage: probe FILE [full]. FILE holds cases: "== name", "-- uri" sections, "!! resolve" between steps.
use rubydex::indexing::{self, LanguageId};
use rubydex::model::{declaration::{Ancestor, Ancestors, Declaration}, graph::Graph};
use rubydex::resolution::Resolver;
fn dump(graph: &Graph, full: bool) {
    let mut lines = vec![];
    for r in graph.constant_references().values() {
        let uri = graph.documents()[&r.uri_id()].uri().to_string();
        if uri.starts_with("rubydex:") { continue; }
        let n = graph.names()[r.name_id()].str();
        let s = graph.strings()[n].as_str();
        let t = graph.name_id_to_declaration_id(*r.name_id()).map_or("?".to_string(), |d| graph.declarations()[d].name().to_string());
        lines.push(format!("  ref {uri}:{:04} {s} -> {t}", r.offset().start()));
    }
    if full {
        for d in graph.declarations().values() {
            let mut l = format!("  decl {} {}", d.name(), d.kind());
            if let Declaration::Namespace(n) = d {
                let (k, ids) = match n.ancestors() { Ancestors::Complete(i) => ("C", i), Ancestors::Cyclic(i) => ("Y", i), Ancestors::Partial(i) => ("P", i) };
                l += &format!(" {k}[{}]", ids.iter().map(|a| match a { Ancestor::Complete(i) => graph.declarations()[i].name().to_string(), Ancestor::Partial(n) => format!("?{}", graph.strings()[graph.names()[n].str()].as_str()) }).collect::<Vec<_>>().join(","));
                let mut m: Vec<_> = n.members().values().map(|i| graph.declarations()[i].name().to_string()).collect(); m.sort();
                l += &format!(" m[{}]", m.join(","));
            }
            lines.push(l);
        }
        let mut dead: Vec<_> = rubydex::query::dead_code_candidates(graph).iter().map(|d| graph.declarations()[d].name().to_string()).collect();
        dead.sort();
        lines.push(format!("  dead {}", dead.join(",")));
    }
    lines.sort();
    for l in lines { println!("{l}"); }
}
fn main() {
    let a: Vec<String> = std::env::args().collect();
    let text = std::fs::read_to_string(&a[1]).unwrap();
    let full = a.len() > 2;
    for case in text.split("== ").skip(1) {
        let (name, body) = case.split_once('\n').unwrap();
        println!("== {name}");
        let mut graph = Graph::new();
        for step in body.split("!! resolve\n") {
            for f in step.split("-- ").skip(1) {
                let (uri, src) = f.split_once('\n').unwrap();
                indexing::index_source(&mut graph, format!("file:///{uri}").into(), src, &LanguageId::Ruby);
            }
            Resolver::new(&mut graph).resolve();
        }
        dump(&graph, full);
    }
}
