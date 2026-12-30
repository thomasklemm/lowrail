
#[cfg(test)]
mod audit_strings {
    use crate::indexing::{IndexerBackend, LanguageId, build_local_graph};
    use crate::model::{definitions::Definition, ids::StringId};
    use std::collections::{BTreeMap, HashMap};

    /// Definition kinds that share a string whose count is lower than the number of times deleting the file untracks it.
    fn audit(src: &str, lang: &LanguageId, backend: IndexerBackend) -> Vec<(String, u32, u32, String)> {
        let g = build_local_graph("file:///a.rb".into(), src, lang, backend);
        let mut want: HashMap<StringId, (u32, Vec<String>)> = HashMap::new();
        let mut add = |id: StringId, n: u32, why: &str| { let e = want.entry(id).or_default(); e.0 += n; e.1.push(why.to_string()); };
        let mut uses: HashMap<crate::model::ids::NameId, u32> = HashMap::new();
        for r in g.constant_references().values() { *uses.entry(*r.name_id()).or_default() += 1; }
        for d in g.definitions().values() { if let Some(n) = d.name_id() { *uses.entry(*n).or_default() += 1; } }
        let mut short = Vec::new();
        for (id, n) in g.names() {
            let u = uses.get(id).copied().unwrap_or(0);
            add(*n.str(), u.max(n.ref_count()), "Name");
            if n.ref_count() < u { short.push((g.strings().get(n.str()).unwrap().as_str().to_string(), n.ref_count(), u, "NameCount".to_string())); }
        }
        for r in g.method_references().values() { add(*r.str(), 1, "MethodRef"); }
        for d in g.definitions().values() {
            match d {
                Definition::Class(_) | Definition::SingletonClass(_) | Definition::Module(_) | Definition::Constant(_) | Definition::ConstantAlias(_) | Definition::ConstantVisibility(_) => {}
                Definition::MethodVisibility(d) => add(*d.str_id(), 1, "MethodVisibility"),
                Definition::Method(d) => add(*d.str_id(), 1, "Method"),
                Definition::AttrAccessor(d) => add(*d.str_id(), 1, "AttrAccessor"),
                Definition::AttrReader(d) => add(*d.str_id(), 1, "AttrReader"),
                Definition::AttrWriter(d) => add(*d.str_id(), 1, "AttrWriter"),
                Definition::GlobalVariable(d) => add(*d.str_id(), 1, "GlobalVariable"),
                Definition::InstanceVariable(d) => add(*d.str_id(), 1, "InstanceVariable"),
                Definition::ClassVariable(d) => add(*d.str_id(), 1, "ClassVariable"),
                Definition::MethodAlias(d) => { add(*d.new_name_str_id(), 1, "AliasNew"); add(*d.old_name_str_id(), 1, "AliasOld"); }
                Definition::GlobalVariableAlias(d) => { add(*d.new_name_str_id(), 1, "GAliasNew"); add(*d.old_name_str_id(), 1, "GAliasOld"); }
            }
        }
        short.extend(want.into_iter().filter_map(|(id, (n, mut why))| {
            let s = g.strings().get(&id)?;
            why.sort(); why.dedup();
            (s.ref_count() < n).then(|| (s.as_str().to_string(), s.ref_count(), n, why.join("+")))
        }));
        short
    }

    #[test]
    fn audit_cases() {
        for src in ["module A; extend self; end", "module A; include self; end", "A ||= 1", "A ||= B", "Foo::A ||= 1", "A += 1", "A &&= 1", "A = B ||= 1", "A ||= Class.new { def f; end }", "class A < Struct.new(:a); end", "private_constant :A", "K.new", "class K; K.new; end", "alias_method :v, :s", "alias v s", "module M; module_function; def f; end; end", "module M; def f; end; module_function :f; end", "alias $a $b", "attr_accessor :x", "class K; private def f; end; end", "class K; private :f; end", "class K; private_class_method :f; end", "K.new", "K.f += 1", "x.f ||= 1", "class K; def self.f; @x = 1; end; end", "class << K; end", "module M; module_function; attr_reader :q; end", "X = Class.new { def f; end }", "@a, @b = 1, 2", "$g ||= 1", "@@c += 1", "K.f && 1", "foo&.bar(&:baz)", "undef f"] {
            for b in [IndexerBackend::RubyIndexer, IndexerBackend::OperationBuilder] {
                let which = match b { IndexerBackend::RubyIndexer => "indexer", IndexerBackend::OperationBuilder => "builder" };
                let r = audit(src, &LanguageId::Ruby, b);
                println!("CASE {which} {src:50} {}", if r.is_empty() { "ok".to_string() } else { format!("{r:?}") });
            }
        }
    }

    #[test]
    fn audit_corpus() {
        for b in ["indexer", "builder"] {
            let (mut files, mut bad, mut kinds) = (0, 0, BTreeMap::<String, u32>::new());
            for path in std::fs::read_to_string("/tmp/audit-files").unwrap().lines() {
                let Ok(src) = std::fs::read_to_string(path) else { continue };
                let backend = if b == "indexer" { IndexerBackend::RubyIndexer } else { IndexerBackend::OperationBuilder };
                let r = audit(&src, if path.ends_with(".rbs") { &LanguageId::Rbs } else { &LanguageId::Ruby }, backend);
                files += 1;
                if !r.is_empty() { bad += 1; }
                for (_, _, _, why) in r { *kinds.entry(why).or_default() += 1; }
            }
            println!("CORPUS {b} files={files} undercounted={bad} {kinds:?}");
        }
    }
}
