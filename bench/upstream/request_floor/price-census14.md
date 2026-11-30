# docs/upstream/data/rails-main-census-14/labels/c14m-interpreter.json.gz: 71 workloads; inclusive Ir as % of each workload

| Candidate | Mean | Reach (≥ 0.1%) | Max |
| --- | ---: | ---: | --- |
| RF1 formats= validates every Mime symbol | 0.00% | 0/71 | 0.00% (blog GET articles) |
| RF2 EventReporter#emitting? (structured events gate) | 0.47% | 60/71 | 2.20% (blog GET article.json) |
| RF2b EventReporter#notify | 0.35% | 28/71 | 2.54% (codetriage GET home) |
| RF3 BroadcastLogger#method_missing | 0.16% | 40/71 | 0.86% (blog GET article.json) |
| RF4 Request#POST | 0.00% | 1/71 | 0.23% (codetriage GET subscribers) |
| RF4b ParameterFilter#call | 0.34% | 21/71 | 4.09% (hackatime PATCH display name (Inertia redirect)) |
| RF5 Rails::Rack::Logger#started_request_message | 0.00% | 0/71 | 0.00% (blog GET articles) |
| RF6 EventReporter#resolve_payload | 0.00% | 0/71 | 0.00% (blog GET articles) |
| RF7 EventReporter::LogSubscriber#log_level_satisfied? | 0.20% | 39/71 | 1.05% (codetriage GET home) |
| RF8 static FileHandler#attempt | 0.00% | 0/71 | 0.00% (blog GET articles) |
| BroadcastLogger log calls (info/debug/add, incl.) | 0.01% | 2/71 | 0.23% (codetriage GET repo info.json) |
| Logger::LogDevice#write | 0.00% | 0/71 | 0.00% (blog GET articles) |
