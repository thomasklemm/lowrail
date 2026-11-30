# Census workloads, logging as generated against :fatal (Ruby 4.0.10, interpreter, Rails main 8b77cc819b)

| App | Workload | Generated Ir | :fatal Ir | Δ % of generated | A/A (max of both) | Δ objects | GC runs |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | GET article.json | 3060172 | 2725752 | 10.93% | 0.05% | 85.0 | 0 |
| blog | PATCH article.json | 5285564 | 4726490 | 10.58% | 0.06% | 162.0 | 0 |
| blog | PATCH article (redirect) | 6195754 | 5586001 | 9.84% | 0.07% | 174.8 | 0 |
| blog | perform Turbo::Streams::ActionBroadcastJob | 3481833 | 3202525 | 8.02% | 0.17% | -238.7 | 0 |
| blog | POST comment (redirect) | 8395891 | 7805816 | 7.03% | 0.17% | 253.2 | 0 |
| blog | GET articles.json | 5058434 | 4728636 | 6.52% | 0.20% | 83.0 | 0 |
| blog | GET article edit | 6883661 | 6589917 | 4.27% | 0.09% | 59.5 | 0 |
| blog | GET article | 9124594 | 8844180 | 3.07% | 0.06% | 62.2 | 0 |
| blog | GET articles | 9789406 | 9559145 | 2.35% | 0.28% | 55.1 | 0 |
| blog | POST article invalid (422) | 16023723 | 15716317 | 1.92% | 0.14% | 68.0 | 0 |
| react-starter-kit | PATCH profile (Inertia redirect) | 6571160 | 6211037 | 5.48% | 0.33% | 93.9 | 0 |
| react-starter-kit | GET dashboard (Inertia JSON) | 6072790 | 5751875 | 5.28% | 0.13% | 80.5 | 0 |
| react-starter-kit | PATCH profile invalid (Inertia errors) | 7024438 | 6670628 | 5.04% | 0.10% | 100.3 | 0 |
| react-starter-kit | GET dashboard | 8026485 | 7704080 | 4.02% | 0.08% | 83.9 | 0 |
| react-starter-kit | GET home | 8011233 | 7698085 | 3.91% | 0.24% | 80.1 | 0 |
| react-starter-kit | GET settings profile | 8004569 | 7698422 | 3.82% | 0.14% | 66.0 | 0 |
| react-starter-kit | GET settings sessions | 8862422 | 8542941 | 3.60% | 0.08% | 75.8 | 0 |
| react-starter-kit | deliver UserMailer#email_verification | 4495935 | 4500929 | -0.11% | 0.15% | -0.6 | 0 |
| redprints-cfp | GET proposals (Inertia JSON) | 6616450 | 6275343 | 5.16% | 0.20% | 87.4 | 0 |
| redprints-cfp | GET home | 6631186 | 6348962 | 4.26% | 0.70% | 59.3 | 0 |
| redprints-cfp | PATCH proposal (Inertia redirect) | 10108715 | 9690916 | 4.13% | 0.21% | 117.2 | 0 |
| redprints-cfp | POST proposal invalid (Inertia errors) | 11745523 | 11354124 | 3.33% | 0.07% | 97.7 | 0 |
| redprints-cfp | GET proposals | 7638835 | 7384883 | 3.32% | 0.14% | 42.0 | 0 |
| redprints-cfp | GET proposal | 10426726 | 10121442 | 2.93% | 0.14% | 65.8 | 0 |
| redprints-cfp | GET proposal edit | 10629088 | 10356969 | 2.56% | 0.11% | 54.4 | 0 |
| redprints-cfp | deliver ProposalMailer#proposal_submitted | 5762042 | 5763600 | -0.03% | 0.06% | -0.4 | 0 |

26 workloads; Δ mean 4.66%, median 4.13%, max 10.93% (blog GET article.json); 24 beyond their A/A with no GC in any window; objects Δ mean 71.8 of 1948.5

## Where the difference goes (method self Ir, generated − :fatal, as % of the generated request; mean over workloads)

| Category | Mean | Max |
| --- | ---: | ---: |
| log: subscribers (messages) | 1.04% | 3.20% |
| structured events | 1.04% | 2.27% |
| other (Ruby core, gems) | 0.82% | 3.02% |
| log: Logger level/add | 0.28% | 0.92% |
| log: IO write | 0.28% | 0.66% |
| log: Rails::Rack::Logger | 0.18% | 0.40% |
| executor & reloader | 0.14% | 0.52% |
| log: formatting | 0.13% | 0.35% |
| log: TaggedLogging | 0.13% | 0.31% |
| RemoteIp | 0.12% | 0.43% |
| log: broadcast | 0.11% | 0.29% |
| controller dispatch & action | 0.10% | 0.32% |
| other middleware | 0.10% | 0.82% |
| rendering & formats | 0.10% | 1.42% |
| instrumentation | 0.09% | 0.31% |
| request object | 0.05% | 0.58% |
