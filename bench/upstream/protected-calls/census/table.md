## Per workload (calls per request after warm-up)

| app | workload | protected sends | ok | denied | sites |
| --- | --- | ---: | ---: | ---: | ---: |
| blog | GET articles | 115.0 | 115.0 | 0.0 | 6 |
| blog | GET article | 126.0 | 126.0 | 0.0 | 9 |
| blog | GET article edit | 66.0 | 66.0 | 0.0 | 7 |
| blog | GET articles.json | 10.0 | 10.0 | 0.0 | 3 |
| blog | GET article.json | 7.0 | 7.0 | 0.0 | 4 |
| blog | PATCH article (redirect) | 16.0 | 16.0 | 0.0 | 6 |
| blog | POST article invalid (422) | 78.0 | 78.0 | 0.0 | 9 |
| blog | POST comment (redirect) | 36.5 | 36.5 | 0.0 | 12 |
| blog | PATCH article.json | 23.0 | 23.0 | 0.0 | 6 |
| blog | perform Turbo::Streams::ActionBroadcastJob | 18.0 | 18.0 | 0.0 | 6 |
| casa | GET dashboard | 235.0 | 235.0 | 0.0 | 14 |
| casa | GET casa cases | 391.0 | 391.0 | 0.0 | 16 |
| casa | GET casa case | 612.0 | 612.0 | 0.0 | 11 |
| casa | GET casa case edit | 715.0 | 715.0 | 0.0 | 14 |
| casa | GET volunteers | 581.0 | 581.0 | 0.0 | 15 |
| casa | GET supervisors | 400.0 | 400.0 | 0.0 | 16 |
| casa | GET case contacts | 831.0 | 831.0 | 0.0 | 18 |
| casa | POST api sign_in.json | 14.0 | 14.0 | 0.0 | 4 |
| casa | PATCH casa case (redirect) | 102.0 | 102.0 | 0.0 | 13 |
| casa | PATCH casa case.json | 98.0 | 98.0 | 0.0 | 11 |
| hackatime | GET dashboard | 359.0 | 359.0 | 0.0 | 31 |
| hackatime | GET projects | 310.0 | 310.0 | 0.0 | 33 |
| hackatime | GET leaderboards | 282.0 | 282.0 | 0.0 | 28 |
| hackatime | GET settings profile | 315.0 | 315.0 | 0.0 | 28 |
| hackatime | GET dashboard (Inertia XHR) | 275.0 | 275.0 | 0.0 | 29 |
| hackatime | GET dashboard stats (deferred) | 152.0 | 152.0 | 0.0 | 27 |
| hackatime | GET leaderboard entries (deferred) | 69.0 | 69.0 | 0.0 | 22 |
| hackatime | PATCH display name (Inertia redirect) | 80.0 | 80.0 | 0.0 | 26 |
| hackatime | PATCH username invalid (Inertia 422) | 236.0 | 236.0 | 0.0 | 30 |
| hackatime | GET statusbar today | 76.0 | 76.0 | 0.0 | 22 |
| hackatime | POST heartbeat | 77.0 | 77.0 | 0.0 | 24 |
| hackatime | perform DashboardRollupRefreshJob | 91.0 | 91.0 | 0.0 | 21 |
| pingcrm | GET dashboard | 96.0 | 96.0 | 0.0 | 7 |
| pingcrm | GET contacts | 111.0 | 111.0 | 0.0 | 10 |
| pingcrm | GET organizations | 111.0 | 111.0 | 0.0 | 10 |
| pingcrm | GET contact edit | 109.0 | 109.0 | 0.0 | 8 |
| pingcrm | GET contacts (Inertia JSON) | 56.0 | 56.0 | 0.0 | 10 |
| pingcrm | GET organizations (Inertia JSON) | 56.0 | 56.0 | 0.0 | 10 |
| pingcrm | PUT contact (Inertia redirect) | 39.0 | 39.0 | 0.0 | 9 |
| pingcrm | POST contact invalid (Inertia errors) | 44.0 | 44.0 | 0.0 | 10 |
| react-starter-kit | GET home | 56.0 | 56.0 | 0.0 | 4 |
| react-starter-kit | GET dashboard | 56.0 | 56.0 | 0.0 | 4 |
| react-starter-kit | GET settings profile | 56.0 | 56.0 | 0.0 | 4 |
| react-starter-kit | GET settings sessions | 63.0 | 63.0 | 0.0 | 4 |
| react-starter-kit | GET dashboard (Inertia JSON) | 35.0 | 35.0 | 0.0 | 3 |
| react-starter-kit | PATCH profile (Inertia redirect) | 39.0 | 39.0 | 0.0 | 7 |
| react-starter-kit | PATCH profile invalid (Inertia errors) | 38.0 | 38.0 | 0.0 | 6 |
| react-starter-kit | deliver UserMailer#email_verification | 2.0 | 2.0 | 0.0 | 2 |
| redprints-cfp | GET home | 73.0 | 73.0 | 0.0 | 7 |
| redprints-cfp | GET proposals | 85.0 | 85.0 | 0.0 | 11 |
| redprints-cfp | GET proposal | 104.0 | 104.0 | 0.0 | 11 |
| redprints-cfp | GET proposal edit | 102.0 | 102.0 | 0.0 | 11 |
| redprints-cfp | GET proposals (Inertia JSON) | 36.0 | 36.0 | 0.0 | 9 |
| redprints-cfp | PATCH proposal (Inertia redirect) | 45.0 | 45.0 | 0.0 | 12 |
| redprints-cfp | POST proposal invalid (Inertia errors) | 42.0 | 42.0 | 0.0 | 10 |
| redprints-cfp | deliver ProposalMailer#proposal_submitted | 2.0 | 2.0 | 0.0 | 2 |
| writebook | GET books | 339.0 | 339.0 | 0.0 | 12 |
| writebook | GET book | 475.0 | 475.0 | 0.0 | 13 |
| writebook | GET leaf | 517.0 | 517.0 | 0.0 | 13 |
| writebook | GET leaf.md | 98.0 | 98.0 | 0.0 | 13 |
| writebook | PATCH page (turbo_stream) | 268.0 | 268.0 | 0.0 | 19 |
| writebook | POST search | 345.0 | 345.0 | 0.0 | 13 |
| writebook | POST page (turbo_stream) | 235.0 | 235.0 | 0.0 | 20 |
| writebook | perform Turbo::Streams::BroadcastJob | 6.0 | 6.0 | 0.0 | 1 |

## Per app

| app | workloads | protected sends per request (mean over workloads) |
| --- | ---: | ---: |
| blog | 10 | 49.6 |
| casa | 10 | 397.9 |
| hackatime | 12 | 193.5 |
| pingcrm | 8 | 77.8 |
| react-starter-kit | 8 | 43.1 |
| redprints-cfp | 8 | 61.1 |
| writebook | 8 | 285.4 |

## Per call site (52 sites, 64 workloads)

Calls per request: summed over workloads / mean per workload that reaches the site / the largest workload.

| site | callee | method type | owner | calls/request sum / mean / max | denied sum | workloads | apps |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `activesupport/lib/active_support/ordered_options.rb:108` | `ActiveSupport::OrderedOptions#_get` | cfunc | Rails activesupport | 5075.2 / 83.2 / 430.0 | 0.0 | 61 | 7 (blog, casa, hackatime, pingcrm, react-starter-kit, redprints-cfp, writebook) |
| `activerecord/lib/active_record/relation/where_clause.rb:22` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 1275.0 / 24.5 / 175.0 | 0.0 | 52 | 7 (blog, casa, hackatime, pingcrm, react-starter-kit, redprints-cfp, writebook) |
| `activerecord/lib/active_record/relation/where_clause.rb:32` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 812.0 / 15.6 / 110.0 | 0.0 | 52 | 7 (blog, casa, hackatime, pingcrm, react-starter-kit, redprints-cfp, writebook) |
| `actionpack/lib/action_dispatch/journey/visitors.rb:46` | `ActionDispatch::Journey::Format#add_to` | iseq | Rails actionpack | 584.0 / 14.6 / 101.0 | 0.0 | 40 | 7 (blog, casa, hackatime, pingcrm, react-starter-kit, redprints-cfp, writebook) |
| `actionpack/lib/action_controller/metal/strong_parameters.rb:1248` | `ActionController::Parameters#permitted=` | attrset | Rails actionpack | 34.0 / 1.6 / 3.0 | 0.0 | 21 | 7 (blog, casa, hackatime, pingcrm, react-starter-kit, redprints-cfp, writebook) |
| `activemodel/lib/active_model/attribute_set.rb:463` | `ActiveModel::LazyIndexedAttributeSet#transform_attributes!` | iseq | Rails activemodel | 26.0 / 1.7 / 6.0 | 0.0 | 15 | 7 (blog, casa, hackatime, pingcrm, react-starter-kit, redprints-cfp, writebook) |
| `actionview/lib/action_view/routing_url_for.rb:140` | `ActionDispatch::Routing::UrlFor#optimize_routes_generation?` | iseq | Rails actionview | 463.0 / 16.0 / 99.0 | 0.0 | 29 | 6 (blog, casa, hackatime, react-starter-kit, redprints-cfp, writebook) |
| `ipaddr.rb:217` | `IPAddr#begin_addr` | iseq | stdlib ipaddr | 41.0 / 1.0 / 1.0 | 0.0 | 41 | 6 (blog, casa, hackatime, pingcrm, redprints-cfp, writebook) |
| `ipaddr.rb:217` | `IPAddr#end_addr` | iseq | stdlib ipaddr | 41.0 / 1.0 / 1.0 | 0.0 | 41 | 6 (blog, casa, hackatime, pingcrm, redprints-cfp, writebook) |
| `activerecord/lib/active_record/relation/where_clause.rb:18` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 400.0 / 11.1 / 59.0 | 0.0 | 36 | 5 (casa, hackatime, pingcrm, redprints-cfp, writebook) |
| `activerecord/lib/active_record/relation/predicate_builder.rb:139` | `ActiveRecord::PredicateBuilder#table=` | attrset | Rails activerecord | 211.0 / 11.1 / 79.0 | 0.0 | 19 | 5 (casa, hackatime, pingcrm, redprints-cfp, writebook) |
| `rubygems/version.rb:369` | `Gem::Version#sort_key` | ivar | stdlib rubygems | 71.0 / 1.7 / 7.0 | 0.0 | 42 | 5 (casa, hackatime, pingcrm, redprints-cfp, writebook) |
| `rubygems/version.rb:370` | `Gem::Version#sort_key` | ivar | stdlib rubygems | 71.0 / 1.7 / 7.0 | 0.0 | 42 | 5 (casa, hackatime, pingcrm, redprints-cfp, writebook) |
| `activerecord/lib/active_record/relation/calculations.rb:479` | `ActiveRecord::Calculations#aggregate_column` | iseq | Rails activerecord | 31.0 / 1.6 / 6.0 | 0.0 | 19 | 5 (blog, casa, hackatime, pingcrm, writebook) |
| `actionpack/lib/action_dispatch/middleware/flash.rb:153` | `ActionDispatch::Flash::FlashHash#now_is_loaded?` | iseq | Rails actionpack | 7.0 / 1.0 / 1.0 | 0.0 | 7 | 5 (blog, casa, hackatime, pingcrm, react-starter-kit) |
| `actionpack/lib/action_controller/metal/strong_parameters.rb:1255` | `ActionController::Parameters#permitted=` | attrset | Rails actionpack | 9.0 / 1.1 / 2.0 | 0.0 | 8 | 4 (casa, pingcrm, redprints-cfp, writebook) |
| `<internal:pathname_builtin>:911` | `Pathname#path` | ivar | core pathname_builtin | 12.0 / 1.0 / 1.0 | 0.0 | 12 | 3 (blog, hackatime, react-starter-kit) |
| `activerecord/lib/active_record/relation/where_clause.rb:59` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 12.0 / 1.0 / 1.0 | 0.0 | 12 | 3 (casa, hackatime, writebook) |
| `activerecord/lib/active_record/type/internal/timezone.rb:21` | `ActiveRecord::Type::Internal::Timezone#timezone` | ivar | Rails activerecord | 10.1 / 1.7 / 2.0 | 0.0 | 6 | 3 (blog, casa, hackatime) |
| `activerecord/lib/active_record/relation/calculations.rb:328` | `ActiveRecord::QueryMethods#arel_columns` | iseq | Rails activerecord | 29.0 / 2.6 / 5.0 | 0.0 | 11 | 2 (casa, hackatime) |
| `activerecord/lib/active_record/associations/join_dependency.rb:101` | `ActiveRecord::Associations::JoinDependency#join_root` | ivar | Rails activerecord | 13.0 / 2.6 / 6.0 | 0.0 | 5 | 2 (casa, hackatime) |
| `activerecord/lib/active_record/associations/join_dependency.rb:102` | `ActiveRecord::Associations::JoinDependency#join_root` | ivar | Rails activerecord | 13.0 / 2.6 / 6.0 | 0.0 | 5 | 2 (casa, hackatime) |
| `activerecord/lib/active_record/associations/join_dependency.rb:102` | `ActiveRecord::Associations::JoinDependency#join_type` | ivar | Rails activerecord | 13.0 / 2.6 / 6.0 | 0.0 | 5 | 2 (casa, hackatime) |
| `activerecord/lib/active_record/relation/calculations.rb:534` | `ActiveRecord::QueryMethods#arel_columns` | iseq | Rails activerecord | 10.0 / 1.3 / 2.0 | 0.0 | 8 | 2 (casa, hackatime) |
| `activerecord/lib/active_record/relation/calculations.rb:545` | `ActiveRecord::Calculations#aggregate_column` | iseq | Rails activerecord | 10.0 / 1.3 / 2.0 | 0.0 | 8 | 2 (casa, hackatime) |
| `uri/generic.rb:1167` | `URI::Generic#set_path` | iseq | stdlib uri | 252.0 / 36.0 / 36.0 | 0.0 | 7 | 1 (writebook) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:136` | `Sentry::Scope#breadcrumbs=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:137` | `Sentry::Scope#contexts=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:138` | `Sentry::Scope#extra=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:139` | `Sentry::Scope#tags=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:140` | `Sentry::Scope#user=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:141` | `Sentry::Scope#transaction_name=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:142` | `Sentry::Scope#transaction_source=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:143` | `Sentry::Scope#fingerprint=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:144` | `Sentry::Scope#span=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:145` | `Sentry::Scope#session=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:146` | `Sentry::Scope#propagation_context=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:147` | `Sentry::Scope#attachments=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:148` | `Sentry::Scope#event_processors=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `sentry-ruby-6.7.0/lib/sentry/scope.rb:149` | `Sentry::Scope#attributes=` | attrset | sentry-ruby | 66.0 / 5.5 / 10.0 | 0.0 | 12 | 1 (hackatime) |
| `nokogiri-1.19.7/lib/nokogiri/xml/document.rb:210` | `Nokogiri::XML::Document#initialize_copy_with_args` | cfunc | nokogiri | 20.0 / 10.0 / 10.0 | 0.0 | 2 | 1 (writebook) |
| `nokogiri-1.19.7/lib/nokogiri/xml/node.rb:145` | `Nokogiri::XML::Node#initialize_copy_with_args` | cfunc | nokogiri | 20.0 / 10.0 / 10.0 | 0.0 | 2 | 1 (writebook) |
| `frozen_record-0.27.4/lib/frozen_record/scope.rb:163` | `FrozenRecord::Scope#clear_cache!` | iseq | frozen_record | 13.0 / 1.9 / 3.0 | 0.0 | 7 | 1 (redprints-cfp) |
| `frozen_record-0.27.4/lib/frozen_record/scope.rb:109` | `FrozenRecord::Scope#where!` | iseq | frozen_record | 11.0 / 1.6 / 2.0 | 0.0 | 7 | 1 (redprints-cfp) |
| `activerecord/lib/active_record/reflection.rb:1535` | `ActiveRecord::Reflection::AbstractReflection#actual_source_reflection` | iseq | Rails activerecord | 5.0 / 1.7 / 2.0 | 0.0 | 3 | 1 (casa) |
| `actionpack/lib/action_controller/metal/strong_parameters.rb:1530` | `ActionController::Parameters#permit_filters` | iseq | Rails actionpack | 4.0 / 1.0 / 1.0 | 0.0 | 4 | 1 (blog) |
| `actiontext/lib/action_text/content.rb:105` | `ActionText::Content#attachables_by_sgid=` | attrset | Rails actiontext | 4.0 / 2.0 / 2.0 | 0.0 | 2 | 1 (writebook) |
| `activerecord/lib/active_record/relation/where_clause.rb:84` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 3.0 / 3.0 / 3.0 | 0.0 | 1 | 1 (casa) |
| `activerecord/lib/active_record/relation/calculations.rb:692` | `ActiveRecord::QueryMethods#build_subquery` | iseq | Rails activerecord | 3.0 / 1.5 / 2.0 | 0.0 | 2 | 1 (casa) |
| `frozen_record-0.27.4/lib/frozen_record/scope.rb:114` | `FrozenRecord::Scope#where_not!` | iseq | frozen_record | 2.0 / 1.0 / 1.0 | 0.0 | 2 | 1 (redprints-cfp) |
| `activerecord/lib/active_record/persistence.rb:813` | `ActiveRecord::Associations#association_cache` | iseq | Rails activerecord | 1.0 / 1.0 / 1.0 | 0.0 | 1 | 1 (writebook) |
| `activerecord/lib/active_record/connection_adapters/sqlite3/column.rb:51` | `ActiveRecord::ConnectionAdapters::SQLite3::Column#generated_type` | ivar | Rails activerecord | 0.2 / 0.2 / 0.2 | 0.0 | 1 | 1 (blog) |

## Sites where more than one caller class reaches one receiver class

None: every (site, receiver class) pair saw one caller self class in every workload.

## Replayed guard misses per shared call cache

Per workload and request: protected sends, misses of proto's one-class guard and of proto2's second-chance guard (a miss takes master's path plus the cache update), and the caches with more than one caller class.

| app | workload | sends | proto misses | proto2 misses | caches | caches with >1 caller class |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| blog | GET articles | 115.0 | 0.0 | 0.0 | 6 | 0 |
| blog | GET article | 126.0 | 0.0 | 0.0 | 8 | 0 |
| blog | GET article edit | 66.0 | 0.0 | 0.0 | 7 | 0 |
| blog | GET articles.json | 10.0 | 0.0 | 0.0 | 3 | 0 |
| blog | GET article.json | 7.0 | 0.0 | 0.0 | 4 | 0 |
| blog | PATCH article (redirect) | 16.0 | 0.0 | 0.0 | 6 | 0 |
| blog | POST article invalid (422) | 78.0 | 0.0 | 0.0 | 9 | 0 |
| blog | POST comment (redirect) | 36.5 | 0.2 | 0.2 | 12 | 0 |
| blog | PATCH article.json | 23.0 | 0.0 | 0.0 | 6 | 0 |
| blog | perform Turbo::Streams::ActionBroadcastJob | 18.0 | 0.0 | 0.0 | 5 | 0 |
| casa | GET dashboard | 235.0 | 0.0 | 0.0 | 11 | 0 |
| casa | GET casa cases | 391.0 | 0.0 | 0.0 | 11 | 0 |
| casa | GET casa case | 612.0 | 0.0 | 0.0 | 8 | 0 |
| casa | GET casa case edit | 715.0 | 0.0 | 0.0 | 11 | 0 |
| casa | GET volunteers | 581.0 | 0.0 | 0.0 | 12 | 0 |
| casa | GET supervisors | 400.0 | 0.0 | 0.0 | 13 | 0 |
| casa | GET case contacts | 831.0 | 0.0 | 0.0 | 13 | 0 |
| casa | POST api sign_in.json | 14.0 | 0.0 | 0.0 | 3 | 0 |
| casa | PATCH casa case (redirect) | 102.0 | 0.0 | 0.0 | 12 | 0 |
| casa | PATCH casa case.json | 98.0 | 0.0 | 0.0 | 10 | 0 |
| hackatime | GET dashboard | 359.0 | 0.0 | 0.0 | 28 | 0 |
| hackatime | GET projects | 310.0 | 0.0 | 0.0 | 31 | 0 |
| hackatime | GET leaderboards | 282.0 | 0.0 | 0.0 | 25 | 0 |
| hackatime | GET settings profile | 315.0 | 0.0 | 0.0 | 25 | 0 |
| hackatime | GET dashboard (Inertia XHR) | 275.0 | 0.0 | 0.0 | 26 | 0 |
| hackatime | GET dashboard stats (deferred) | 152.0 | 0.0 | 0.0 | 24 | 0 |
| hackatime | GET leaderboard entries (deferred) | 69.0 | 0.0 | 0.0 | 19 | 0 |
| hackatime | PATCH display name (Inertia redirect) | 80.0 | 0.0 | 0.0 | 23 | 0 |
| hackatime | PATCH username invalid (Inertia 422) | 236.0 | 0.0 | 0.0 | 27 | 0 |
| hackatime | GET statusbar today | 76.0 | 0.0 | 0.0 | 19 | 0 |
| hackatime | POST heartbeat | 77.0 | 0.0 | 0.0 | 21 | 0 |
| hackatime | perform DashboardRollupRefreshJob | 91.0 | 0.0 | 0.0 | 18 | 0 |
| pingcrm | GET dashboard | 96.0 | 0.0 | 0.0 | 5 | 0 |
| pingcrm | GET contacts | 111.0 | 0.0 | 0.0 | 7 | 0 |
| pingcrm | GET organizations | 111.0 | 0.0 | 0.0 | 7 | 0 |
| pingcrm | GET contact edit | 109.0 | 0.0 | 0.0 | 6 | 0 |
| pingcrm | GET contacts (Inertia JSON) | 56.0 | 0.0 | 0.0 | 7 | 0 |
| pingcrm | GET organizations (Inertia JSON) | 56.0 | 0.0 | 0.0 | 7 | 0 |
| pingcrm | PUT contact (Inertia redirect) | 39.0 | 0.0 | 0.0 | 8 | 0 |
| pingcrm | POST contact invalid (Inertia errors) | 44.0 | 0.0 | 0.0 | 8 | 0 |
| react-starter-kit | GET home | 56.0 | 0.0 | 0.0 | 3 | 0 |
| react-starter-kit | GET dashboard | 56.0 | 0.0 | 0.0 | 3 | 0 |
| react-starter-kit | GET settings profile | 56.0 | 0.0 | 0.0 | 3 | 0 |
| react-starter-kit | GET settings sessions | 63.0 | 0.0 | 0.0 | 3 | 0 |
| react-starter-kit | GET dashboard (Inertia JSON) | 35.0 | 0.0 | 0.0 | 2 | 0 |
| react-starter-kit | PATCH profile (Inertia redirect) | 39.0 | 0.0 | 0.0 | 6 | 0 |
| react-starter-kit | PATCH profile invalid (Inertia errors) | 38.0 | 0.0 | 0.0 | 5 | 0 |
| react-starter-kit | deliver UserMailer#email_verification | 2.0 | 0.0 | 0.0 | 2 | 0 |
| redprints-cfp | GET home | 73.0 | 0.0 | 0.0 | 6 | 0 |
| redprints-cfp | GET proposals | 85.0 | 0.0 | 0.0 | 8 | 0 |
| redprints-cfp | GET proposal | 104.0 | 0.0 | 0.0 | 8 | 0 |
| redprints-cfp | GET proposal edit | 102.0 | 0.0 | 0.0 | 8 | 0 |
| redprints-cfp | GET proposals (Inertia JSON) | 36.0 | 0.0 | 0.0 | 6 | 0 |
| redprints-cfp | PATCH proposal (Inertia redirect) | 45.0 | 0.0 | 0.0 | 8 | 0 |
| redprints-cfp | POST proposal invalid (Inertia errors) | 42.0 | 0.0 | 0.0 | 7 | 0 |
| redprints-cfp | deliver ProposalMailer#proposal_submitted | 2.0 | 0.0 | 0.0 | 2 | 0 |
| writebook | GET books | 339.0 | 0.0 | 0.0 | 9 | 0 |
| writebook | GET book | 475.0 | 0.0 | 0.0 | 9 | 0 |
| writebook | GET leaf | 517.0 | 0.0 | 0.0 | 9 | 0 |
| writebook | GET leaf.md | 98.0 | 0.0 | 0.0 | 9 | 0 |
| writebook | PATCH page (turbo_stream) | 268.0 | 0.0 | 0.0 | 14 | 0 |
| writebook | POST search | 345.0 | 0.0 | 0.0 | 9 | 0 |
| writebook | POST page (turbo_stream) | 235.0 | 0.0 | 0.0 | 16 | 0 |
| writebook | perform Turbo::Streams::BroadcastJob | 6.0 | 0.0 | 0.0 | 1 | 0 |

Caches by proto misses (summed per request over workloads):

| receiver class | callee | sends | proto misses | proto2 misses | caller classes (max) | apps |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| `ActiveRecord::ConnectionAdapters::SQLite3::Column` | `ActiveRecord::ConnectionAdapters::SQLite3::Column#generated_type` | 0.2 | 0.1 | 0.1 | 1 | blog |
| `ActiveRecord::Type::DateTime` | `ActiveRecord::Type::Internal::Timezone#timezone` | 0.1 | 0.1 | 0.1 | 1 | blog |
