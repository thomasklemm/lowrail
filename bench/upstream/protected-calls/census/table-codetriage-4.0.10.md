## Per workload (calls per request after warm-up)

| app | workload | protected sends | ok | denied | sites |
| --- | --- | ---: | ---: | ---: | ---: |
| codetriage | GET home | 165.0 | 165.0 | 0.0 | 20 |
| codetriage | GET repo | 294.0 | 294.0 | 0.0 | 23 |
| codetriage | GET subscribers | 179.0 | 179.0 | 0.0 | 23 |
| codetriage | GET user edit (signed in) | 148.0 | 148.0 | 0.0 | 19 |
| codetriage | GET repo info.json | 46.0 | 46.0 | 0.0 | 19 |
| codetriage | PATCH repo subscription (redirect) | 61.0 | 61.0 | 0.0 | 22 |
| codetriage | perform SendSingleTriageEmailJob | 47.0 | 47.0 | 0.0 | 23 |

## Per app

| app | workloads | protected sends per request (mean over workloads) |
| --- | ---: | ---: |
| codetriage | 7 | 134.3 |

## Per call site (30 sites, 7 workloads)

Calls per request: summed over workloads / mean per workload that reaches the site / the largest workload.

| site | callee | method type | owner | calls/request sum / mean / max | denied sum | workloads | apps |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `activesupport/lib/active_support/ordered_options.rb:108` | `ActiveSupport::OrderedOptions#_get` | cfunc | Rails activesupport | 558.0 / 93.0 / 213.0 | 0.0 | 6 | 1 (codetriage) |
| `actionview/lib/action_view/routing_url_for.rb:140` | `ActionDispatch::Routing::UrlFor#optimize_routes_generation?` | iseq | Rails actionview | 42.0 / 10.5 / 13.0 | 0.0 | 4 | 1 (codetriage) |
| `activerecord/lib/active_record/relation/where_clause.rb:22` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 40.0 / 8.0 / 15.0 | 0.0 | 5 | 1 (codetriage) |
| `actionpack/lib/action_dispatch/journey/visitors.rb:46` | `ActionDispatch::Journey::Format#add_to` | iseq | Rails actionpack | 37.0 / 9.3 / 12.0 | 0.0 | 4 | 1 (codetriage) |
| `activerecord/lib/active_record/relation/where_clause.rb:18` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 16.0 / 3.2 / 5.0 | 0.0 | 5 | 1 (codetriage) |
| `activerecord/lib/active_record/relation/where_clause.rb:32` | `ActiveRecord::Relation::WhereClause#predicates` | ivar | Rails activerecord | 16.0 / 3.2 / 6.0 | 0.0 | 5 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:136` | `Sentry::Scope#breadcrumbs=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:137` | `Sentry::Scope#contexts=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:138` | `Sentry::Scope#extra=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:139` | `Sentry::Scope#tags=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:140` | `Sentry::Scope#user=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:141` | `Sentry::Scope#transaction_name=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:142` | `Sentry::Scope#transaction_source=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:143` | `Sentry::Scope#fingerprint=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:144` | `Sentry::Scope#span=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:145` | `Sentry::Scope#session=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:146` | `Sentry::Scope#propagation_context=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:147` | `Sentry::Scope#attachments=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:148` | `Sentry::Scope#event_processors=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `sentry-ruby-7.0.0/lib/sentry/scope.rb:149` | `Sentry::Scope#attributes=` | attrset | sentry-ruby | 14.0 / 2.0 / 2.0 | 0.0 | 7 | 1 (codetriage) |
| `activerecord/lib/active_record/relation/predicate_builder.rb:139` | `ActiveRecord::PredicateBuilder#table=` | attrset | Rails activerecord | 10.0 / 2.5 / 4.0 | 0.0 | 4 | 1 (codetriage) |
| `actionpack/lib/action_controller/metal/strong_parameters.rb:1248` | `ActionController::Parameters#permitted=` | attrset | Rails actionpack | 7.0 / 3.5 / 6.0 | 0.0 | 2 | 1 (codetriage) |
| `ipaddr.rb:195` | `IPAddr#begin_addr` | iseq | stdlib ipaddr | 4.0 / 1.0 / 1.0 | 0.0 | 4 | 1 (codetriage) |
| `ipaddr.rb:195` | `IPAddr#end_addr` | iseq | stdlib ipaddr | 4.0 / 1.0 / 1.0 | 0.0 | 4 | 1 (codetriage) |
| `activerecord/lib/active_record/relation/calculations.rb:328` | `ActiveRecord::QueryMethods#arel_columns` | iseq | Rails activerecord | 3.0 / 1.5 / 2.0 | 0.0 | 2 | 1 (codetriage) |
| `activemodel/lib/active_model/attribute_set.rb:463` | `ActiveModel::LazyIndexedAttributeSet#transform_attributes!` | iseq | Rails activemodel | 3.0 / 1.5 / 2.0 | 0.0 | 2 | 1 (codetriage) |
| `actionpack/lib/action_dispatch/middleware/flash.rb:153` | `ActionDispatch::Flash::FlashHash#now_is_loaded?` | iseq | Rails actionpack | 1.0 / 1.0 / 1.0 | 0.0 | 1 | 1 (codetriage) |
| `activerecord/lib/active_record/associations/join_dependency.rb:101` | `ActiveRecord::Associations::JoinDependency#join_root` | ivar | Rails activerecord | 1.0 / 1.0 / 1.0 | 0.0 | 1 | 1 (codetriage) |
| `activerecord/lib/active_record/associations/join_dependency.rb:102` | `ActiveRecord::Associations::JoinDependency#join_root` | ivar | Rails activerecord | 1.0 / 1.0 / 1.0 | 0.0 | 1 | 1 (codetriage) |
| `activerecord/lib/active_record/associations/join_dependency.rb:102` | `ActiveRecord::Associations::JoinDependency#join_type` | ivar | Rails activerecord | 1.0 / 1.0 / 1.0 | 0.0 | 1 | 1 (codetriage) |

## Sites where more than one caller class reaches one receiver class

None: every (site, receiver class) pair saw one caller self class in every workload.

## Replayed guard misses per shared call cache

Per workload and request: protected sends, misses of proto's one-class guard and of proto2's second-chance guard (a miss takes master's path plus the cache update), and the caches with more than one caller class.

| app | workload | sends | proto misses | proto2 misses | caches | caches with >1 caller class |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| codetriage | GET home | 165.0 | 0.0 | 0.0 | 20 | 0 |
| codetriage | GET repo | 294.0 | 0.0 | 0.0 | 21 | 0 |
| codetriage | GET subscribers | 179.0 | 0.0 | 0.0 | 21 | 0 |
| codetriage | GET user edit (signed in) | 148.0 | 0.0 | 0.0 | 19 | 0 |
| codetriage | GET repo info.json | 46.0 | 0.0 | 0.0 | 17 | 0 |
| codetriage | PATCH repo subscription (redirect) | 61.0 | 0.0 | 0.0 | 20 | 0 |
| codetriage | perform SendSingleTriageEmailJob | 47.0 | 0.0 | 0.0 | 20 | 0 |

Caches by proto misses (summed per request over workloads):

| receiver class | callee | sends | proto misses | proto2 misses | caller classes (max) | apps |
| --- | --- | ---: | ---: | ---: | ---: | --- |
