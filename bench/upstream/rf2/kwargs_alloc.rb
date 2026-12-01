# Objects per call for argument-forwarding shapes: does an empty **kwargs (named, anonymous, via ...) allocate?
def sink_kw(a, p = nil, d: 1, f: true, **kw) = nil
def sink_plain(a, p = nil, d: 1, f: true) = nil
def sink_blk(a, d, f) = (yield if false; nil)
def fwd_named(a, p = nil, d: 1, **kw, &) = sink_kw(a, p, d: d + 1, f: false, **kw, &)
def fwd_anon(a, p = nil, d: 1, **, &) = sink_kw(a, p, d: d + 1, f: false, **, &)
def fwd_dots(...) = sink_kw(...)
def fwd_dots_plain(...) = sink_plain(...)
def fwd_to_plain(a, p = nil, d: 1, **kw, &) = sink_plain(a, p, d: d + 1, f: false)
def fwd_noks(a, d: 1, &) = sink_blk(a, d + 1, false, &)
def c(n = 10_000) = (x = GC.stat(:total_allocated_objects); n.times { yield }; (GC.stat(:total_allocated_objects) - x).fdiv(n))
puts RUBY_DESCRIPTION
{ "sink with **kw, no keywords" => -> { sink_kw(1) },
  "sink with **kw, only declared keywords" => -> { sink_kw(1, d: 2) },
  "sink without **kw" => -> { sink_plain(1, d: 2) },
  "named **kw forwarded to **kw" => -> { fwd_named(1) { 1 } },
  "anonymous ** forwarded to **kw" => -> { fwd_anon(1) { 1 } },
  "... forwarded to **kw" => -> { fwd_dots(1, d: 2) { 1 } },
  "... forwarded to plain keywords" => -> { fwd_dots_plain(1, d: 2) { 1 } },
  "**kw method calling a plain-keyword method" => -> { fwd_to_plain(1) { 1 } },
  "declared keyword only, block forwarded" => -> { fwd_noks(1) { 1 } },
}.each { |label, l| l.call; printf("%-45s %.2f\n", label, c(&l)) }
