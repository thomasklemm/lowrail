h = { "id" => 1, "title" => "Hello" }
UpstreamBench.report("hash merge") { h.merge("body" => "x") }
UpstreamBench.report("array map") { [1, 2, 3].map { _1 + 1 } }
UpstreamBench.report("kwargs") { ->(a:, **o) { o }.call(a: 1, b: 2) }
