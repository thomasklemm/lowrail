
#[test]
fn zz_rdx14_probe() {
    let core = "class Thread\n  class Mutex\n    def lock: () -> self\n    def self.make: () -> self\n    LIMIT: Integer\n  end\nend\nclass Mutex = Thread::Mutex\n";
    let psych = "module Psych\n  def self.load: () -> void\nend\nmodule YAML = Psych\n";
    let net = "module Net\n  class SMTP\n  end\n  class SMTPSession = SMTP\nend\nclass Top = ::Net::SMTP\nclass Net::Qual = Net::SMTP\n";
    let cases: &[(&str, &[(&str, &str)])] = &[
        ("read", &[("c.rbs", core), ("a.rb", "Mutex.new\nMutex.make\nMutex::LIMIT\nThread::Mutex.new")]),
        ("ruby first", &[("a.rb", "Mutex.new"), ("c.rbs", core)]),
        ("subclass", &[("c.rbs", core), ("a.rb", "class MyLock < Mutex; end")]),
        ("reopen method", &[("c.rbs", core), ("a.rb", "class Mutex; def extra; end; K = 1; end\nMutex::K")]),
        ("reopen self method ivar", &[("c.rbs", core), ("a.rb", "class Mutex; def self.x; @a ||= 1; end; @b = 1; attr_reader :z; include Comparable; end")]),
        ("reopen a.rb sorts first", &[("z.rbs", core), ("a.rb", "class Mutex; def self.x; @a ||= 1; end; def extra; end; end")]),
        ("reopen singleton", &[("c.rbs", core), ("a.rb", "class << Mutex; def y; end; end")]),
        ("own Mutex in module", &[("c.rbs", core), ("a.rb", "module App; class Mutex; def mine; end; end; Mutex.new; end")]),
        ("module", &[("c.rbs", psych), ("a.rb", "YAML.load\nmodule YAML; def self.more; end; end")]),
        ("nested", &[("c.rbs", net), ("a.rb", "Net::SMTPSession.new\nTop.new\nNet::Qual.new")]),
        ("ruby alias too", &[("c.rbs", psych), ("a.rb", "module Psych; end\nYAML = Psych unless defined?(YAML)\nYAML.load")]),
        ("missing target", &[("c.rbs", "class A = Gone::B\n"), ("a.rb", "A.new")]),
        ("self and cycle", &[("c.rbs", "class A = A\nclass B = C\nclass C = B\n"), ("a.rb", "A.new; B.new; class B; def x; end; end")]),
    ];
    for (name, files) in cases {
        for delete in [None, Some(0), Some(1)] {
            let mut context = graph_test();
            for (uri, src) in *files {
                let uri = format!("file:///{uri}");
                if uri.ends_with(".rbs") { context.index_rbs_uri(&uri, src) } else { context.index_uri(&uri, src) }
            }
            context.resolve();
            if let Some(i) = delete {
                context.delete_uri(&format!("file:///{}", files[i].0));
                context.resolve();
            }
            let g = context.graph();
            let mut decls: Vec<_> = g.declarations().values().filter(|d| !d.definitions().is_empty() && !["BasicObject", "Class", "Kernel", "Module", "Object"].contains(&d.name()))
                .map(|d| format!("{}:{}={}", d.name(), d.kind(), d.reference_count())).collect();
            decls.sort();
            let mut unresolved: Vec<_> = g.constant_references().values().filter_map(|r| {
                let n = g.names().get(r.name_id()).unwrap();
                matches!(n, NameRef::Unresolved(_)).then(|| format!("{}@{}", g.strings().get(n.str()).unwrap().as_str(), r.offset().start()))
            }).collect();
            unresolved.sort();
            println!("PROBE|{name}|del={delete:?}|{decls:?}|unresolved={unresolved:?}|{:?}", context.format_diagnostics(&[]));
        }
    }
}
