# .lowrail/private/cpu-census-logging/lgen: 26 workloads; inclusive Ir as % of each workload

| Candidate | Mean | Reach (≥ 0.1%) | Max |
| --- | ---: | ---: | --- |
| RF1 formats= validates every Mime symbol | 0.04% | 1/26 | 0.21% (blog GET article.json) |
| RF2 EventReporter#emitting? (structured events gate) | 0.54% | 23/26 | 1.41% (blog GET article.json) |
| RF2b EventReporter#notify | 3.78% | 24/26 | 9.48% (blog perform Turbo::Streams::ActionBroadcastJob) |
| RF3 BroadcastLogger#method_missing | 0.27% | 23/26 | 0.64% (blog GET article.json) |
| RF4 Request#POST | 0.67% | 23/26 | 5.05% (blog PATCH article (redirect)) |
| RF4b ParameterFilter#call | 0.58% | 23/26 | 1.56% (redprints-cfp PATCH proposal (Inertia redirect)) |
| RF5 Rails::Rack::Logger#started_request_message | 0.75% | 23/26 | 2.02% (blog GET article.json) |
| RF6 EventReporter#resolve_payload | 0.30% | 24/26 | 0.66% (blog GET article.json) |
| RF7 EventReporter::LogSubscriber#log_level_satisfied? | 0.87% | 24/26 | 2.05% (blog GET article.json) |
| RF8 static FileHandler#attempt | 0.38% | 15/26 | 0.96% (react-starter-kit GET dashboard (Inertia JSON)) |
| BroadcastLogger log calls (info/debug/add, incl.) | 2.42% | 24/26 | 6.06% (blog PATCH article.json) |
| Logger::LogDevice#write | 0.35% | 24/26 | 0.88% (blog GET article.json) |
