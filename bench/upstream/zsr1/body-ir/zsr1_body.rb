require "uri"

def lead(s, *a) = a
def lead_kw(s, *a, default: 1) = a
def exact(*a) = a
def unused(s, *) = s
def call_lead(x) = lead(*x, 4)
def call_lead_kw(x) = lead_kw(*x, 4)
def call_exact(x) = exact(*x, 4)
def call_unused(x) = unused(*x, 4)
def call_plain(x) = lead(*x)

X = [1, 2, 3].freeze
LONG = (1..19).to_a.freeze
def call_long(x) = lead(*x, 4)
URL = "https://example.com/rooms/1?page=2"

UpstreamBench.report("URI.parse") { URI.parse(URL) }
UpstreamBench.report("lead(*x, 4)") { call_lead(X) }
UpstreamBench.report("lead_kw(*x, 4)") { call_lead_kw(X) }
UpstreamBench.report("exact(*x, 4)") { call_exact(X) }
UpstreamBench.report("unused rest") { call_unused(X) }
UpstreamBench.report("20 elements") { call_long(LONG) }
UpstreamBench.report("control: lead(*x)") { call_plain(X) }
