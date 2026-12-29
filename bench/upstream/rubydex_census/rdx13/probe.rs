
#[test]
fn zz_rdx13_probe() {
    let cases = [
        "factory::Thing::A", "factory::Thing::A::B", "handler.call(factory::Thing::A)", "factory::Thing::A.build",
        "class C; include factory::Thing::A; end", "class C < factory::Thing::A; end", "class C < factory::Thing::A[1]; end",
        "class factory::Thing::A; def x; end; K = 1; end", "class factory::A; def x; end; K = 1; end",
        "module factory::Thing::A; def x; end; K = 1; end", "module factory::A; def x; end; K = 1; end",
        "factory::Thing::A = 1", "factory::A = 1", "factory::Thing::A ||= V", "factory::A ||= V",
        "factory::Thing::A = Class.new { def x; end }", "factory::A = Class.new { def x; end }",
        "factory::Thing::A, Z = 1, 2", "factory::A, Z = 1, 2", "X = factory::Thing::A", "X = factory::A",
        "class << factory::Thing::A; def x; end; end", "class << factory::A; def x; end; end",
        "class C; self::Thing::A; end", "class C; self::A; end", "class C; self::Thing::A = 1; end",
        "factory(Q)::Thing::A", "factory(Q)::A", "Thing::A", "::Thing::A", "Thing::A = 1", "class Thing::A; end",
        "alias_x = factory::Thing::A; factory::Thing::A += 1", "factory::Thing::A::m(R)",
    ];
    for src in cases {
        let context = index_source(src);
        let g = context.graph();
        let name = |id| g.strings().get(g.names().get(id).unwrap().str()).unwrap().as_str().to_string();
        let mut refs: Vec<_> = g.constant_references().values().map(|r| (r.offset().start(), name(r.name_id()))).collect();
        refs.sort();
        let mut defs: Vec<_> = g.definitions().values().map(|d| {
            (d.offset().start(), format!("{}:{}", d.kind(), d.name_id().map_or(String::new(), |i| name(i))))
        }).collect();
        defs.sort();
        let mut diags: Vec<_> = g_diags(&context);
        diags.sort();
        println!("PROBE|{src}|refs={refs:?}|defs={defs:?}|diags={diags:?}");
    }
}

fn g_diags(context: &LocalGraphTest) -> Vec<String> {
    context.graph().document().diagnostics().iter().map(|d| format!("{:?}@{}", d.rule(), d.offset().start())).collect()
}
