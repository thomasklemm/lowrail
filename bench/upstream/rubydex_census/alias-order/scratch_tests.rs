
mod rdx11_scratch {
    use super::*;

    const MODULE: &str = "module Foo\n  module Bar; end\nend\nLegacyFoo = Foo\n";
    const OBJECT: &str = "class Object\n  include Foo::Bar\nend\n";

    fn report(label: &str, context: &crate::test_utils::GraphTest) {
        let decls = context.graph().declarations();
        let foo = decls.get(&DeclarationId::from("Foo")).map_or("missing".to_string(), |d| d.kind().to_string());
        let bar = decls.contains_key(&DeclarationId::from("Foo::Bar"));
        println!("RDX11 {label}: Foo={foo} Foo::Bar={bar}");
    }

    fn run(label: &str, alias_uri: &str, alias_src: &str, extra: Option<&str>) {
        let mut context = graph_test();
        context.index_uri(alias_uri, alias_src);
        context.index_uri("file:///lib/foo.rb", MODULE);
        context.index_uri("file:///lib/object.rb", OBJECT);
        if let Some(src) = extra {
            context.index_uri("file:///lib/legacy.rb", src);
        }
        context.resolve();
        report(label, &context);
    }

    #[test]
    fn rdx11_table() {
        let forms = [
            ("unless-modifier", "Foo = LegacyFoo unless defined?(Foo)\n"),
            ("unless-block", "unless defined?(Foo)\n  Foo = LegacyFoo\nend\n"),
            ("if-not", "if !defined?(Foo)\n  Foo = LegacyFoo\nend\n"),
            ("or-assign", "Foo ||= LegacyFoo\n"),
            ("unconditional", "Foo = LegacyFoo\n"),
        ];
        for (name, src) in forms {
            run(&format!("{name} alias.rb"), "file:///lib/alias.rb", src, None);
            run(&format!("{name} z_alias.rb"), "file:///lib/z_alias.rb", src, None);
        }

        // Incremental: z_alias order resolves to a module; delete foo.rb and resolve again
        let mut context = graph_test();
        context.index_uri("file:///lib/z_alias.rb", "Foo = LegacyFoo unless defined?(Foo)\n");
        context.index_uri("file:///lib/foo.rb", MODULE);
        context.resolve();
        report("incremental z_alias before delete", &context);
        context.delete_uri("file:///lib/foo.rb");
        context.resolve();
        report("incremental z_alias after deleting foo.rb", &context);
        context.index_uri("file:///lib/foo.rb", MODULE);
        context.resolve();
        report("incremental z_alias after re-adding foo.rb", &context);

        let mut context = graph_test();
        context.index_uri("file:///lib/alias.rb", "Foo = LegacyFoo unless defined?(Foo)\n");
        context.resolve();
        report("incremental alias.rb alone", &context);
        context.index_uri("file:///lib/foo.rb", MODULE);
        context.resolve();
        report("incremental alias.rb then adding foo.rb", &context);
    }
}
