
#[test]
fn zz_rdx13_delta() {
    let host = "module Known; end\nclass Host\n  X0 = 1\n  def a; end\n";
    let bodies = [
        "factory::S::Gone.private_constant :X0", "factory::Gone.private_constant :X0", "private_constant :X0",
        "factory::S::Gone.private_constant(*names(Known))", "factory::S::Gone.private_constant",
        "factory::S::Gone.public_constant :X0",
        "factory::S::Gone.alias_method :b, :a", "factory::Gone.alias_method :b, :a", "alias_method :b, :a",
        "factory::S::Gone.private_class_method :a", "factory::S::Gone.attr_accessor :z", "factory::S::Gone.include Known",
        "factory::S::Seg = Class.new { X = 1; use(::Known); def run; end }",
        "factory::Seg = Class.new { X = 1; use(::Known); def run; end }",
        "Seg = Class.new { X = 1; use(::Known); def run; end }",
        "Class.new { X = 1; use(::Known); def run; end }",
        "factory::S::Seg = Module.new { X = 1; use(::Known); def run; end }",
        "factory::S::Seg = Class.new(Known::Up) { X = 1 }", "factory::S::Seg = Class.new", "factory::S::Seg = Class.new(Known)",
        "factory::S::Seg = Class.new { include Known; @a = 1; @@b = 2 }",
        "factory::S::Seg ||= Class.new { X = 1; def run; end }",
        "class factory::S::Seg; X = 1; def run; end; end", "module factory::Seg; X = 1; def run; end; end",
    ];
    for body in bodies {
        let mut context = graph_test();
        context.index_uri("file:///a.rb", &format!("{host}  {body}\nend\n"));
        context.resolve();
        let g = context.graph();
        let mut decls: Vec<_> = g.declarations().iter().filter(|(_, d)| !d.definitions().is_empty())
            .map(|(id, d)| format!("{}:{}", d.name().replace(char::is_numeric, "#"), g.visibility(id).map_or("-".into(), |v| format!("{v:?}")))).collect();
        decls.sort();
        let known = g.declarations().values().find(|d| d.name() == "Known").unwrap().reference_count();
        println!("PROBE|{body}|decls={decls:?}|known_refs={known}|diags={:?}", context.format_diagnostics(&[]));
    }
}
