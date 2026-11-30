# .lowrail/private/cpu-census-logging/lfat: 26 workloads; inclusive Ir as % of each workload

| Candidate | Mean | Reach (≥ 0.1%) | Max |
| --- | ---: | ---: | --- |
| RF1 formats= validates every Mime symbol | 0.05% | 3/26 | 0.15% (blog GET article.json) |
| RF2 EventReporter#emitting? (structured events gate) | 0.74% | 23/26 | 2.00% (blog GET article.json) |
| RF2b EventReporter#notify | 0.21% | 8/26 | 1.63% (blog perform Turbo::Streams::ActionBroadcastJob) |
| RF3 BroadcastLogger#method_missing | 0.30% | 23/26 | 0.81% (blog GET article.json) |
| RF4 Request#POST | 0.79% | 23/26 | 5.84% (blog PATCH article (redirect)) |
| RF4b ParameterFilter#call | 0.61% | 23/26 | 1.67% (blog GET article.json) |
| RF5 Rails::Rack::Logger#started_request_message | 0.00% | 0/26 | 0.00% (blog GET articles) |
| RF6 EventReporter#resolve_payload | 0.00% | 0/26 | 0.00% (blog GET articles) |
| RF7 EventReporter::LogSubscriber#log_level_satisfied? | 0.34% | 24/26 | 0.83% (blog PATCH article (redirect)) |
| RF8 static FileHandler#attempt | 0.40% | 15/26 | 1.19% (blog GET article.json) |
| BroadcastLogger log calls (info/debug/add, incl.) | 0.07% | 4/26 | 0.25% (blog perform Turbo::Streams::ActionBroadcastJob) |
| Logger::LogDevice#write | 0.00% | 0/26 | 0.00% (blog GET articles) |
