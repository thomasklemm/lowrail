#### Boot to first request: i4

| App | Boot Ir (A/A) | Boot objects (A/A) | GCs | First request Ir | First request objects | Cycle 1 / cycle 3 Ir | Models / routes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 5.55 G (0.054%) | 1155 k (0.000%) | 22 | 103 M | 28 k | 107 M / 100 M | 31 / 30 |
| casa | 31.54 G (0.007%) | 2460 k (0.000%) | 28 | 185 M | 28 k | 2801 M / 1252 M | 86 / 317 |
| codetriage | 7.76 G (0.015%) | 1618 k (0.000%) | 25 | 581 M | 105 k | 387 M / 81 M | 20 / 72 |
| hackatime | 8.22 G (0.010%) | 1688 k (0.001%) | 25 | 98 M | 23 k | 1622 M / 340 M | 53 / 243 |
| pingcrm | 5.60 G (0.004%) | 1165 k (0.000%) | 24 | 33 M | 4 k | 273 M / 118 M | 9 / 40 |
| react-starter-kit | 5.31 G (0.017%) | 1149 k (0.000%) | 23 | 59 M | 11 k | 124 M / 73 M | 31 / 43 |
| redprints-cfp | 17.23 G (0.178%) | 5257 k (0.001%) | 42 | 42 M | 6 k | 195 M / 62 M | 26 / 38 |
| writebook | 14.62 G (0.006%) | 1388 k (0.000%) | 23 | 105 M | 22 k | 921 M / 305 M | 21 / 108 |

#### Share of boot + first request instructions by phase: i4

| Phase | blog | casa | codetriage | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 4.1% | 0.7% | 2.8% | 2.8% | 4.1% | 4.3% | 1.3% | 1.6% |
| Bundler.setup | 11.5% | 2.4% | 9.1% | 8.5% | 11.2% | 11.9% | 4.1% | 4.3% |
| Bundler.require | 2.5% | 33.1% | 27.8% | 17.9% | 8.5% | 4.7% | 6.5% | 14.1% |
| Other requires (rails/all, config/application.rb) | 27.4% | 21.0% | 15.4% | 19.2% | 24.6% | 22.7% | 6.6% | 36.6% |
| Initializers (Rails) | 5.5% | 3.7% | 2.9% | 2.0% | 2.8% | 4.9% | 2.0% | 7.8% |
| Initializers (gems) | 0.2% | 0.8% | 0.7% | 1.3% | 0.3% | 0.4% | 0.3% | 0.2% |
| config/initializers | 0.0% | 0.4% | 0.4% | 0.5% | 0.3% | 0.0% | 0.1% | 7.9% |
| on_load hooks | 2.6% | 4.0% | 3.1% | 8.3% | 2.8% | 2.5% | 59.2% | 3.1% |
| Zeitwerk eager load | 13.2% | 5.6% | 5.0% | 10.9% | 4.2% | 13.9% | 7.8% | 4.7% |
| Framework eager_load! | 5.0% | 5.9% | 3.4% | 4.4% | 6.6% | 5.2% | 2.9% | 9.0% |
| TZInfo eager_load! | 25.2% | 4.3% | 16.4% | 18.6% | 25.6% | 27.2% | 7.2% | 8.9% |
| i18n load | 0.0% | 14.6% | 0.0% | 0.2% | 0.0% | 0.0% | 0.1% | 0.1% |
| Routes draw | 0.6% | 2.4% | 5.6% | 2.4% | 8.2% | 0.7% | 0.9% | 0.5% |
| Routes compile | 0.4% | 0.5% | 0.5% | 1.9% | 0.4% | 0.5% | 0.6% | 0.4% |
| Schema and columns | 0.1% | 0.1% | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 0.3% | 0.2% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.1% |
| Templates compile | 0.1% | 0.0% | 3.2% | 0.1% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 1.4% | 0.4% | 3.3% | 1.0% | 0.6% | 1.0% | 0.2% | 0.6% |
| **Total** | 5.65 G | 31.72 G | 8.34 G | 8.32 G | 5.64 G | 5.37 G | 17.27 G | 14.73 G |

#### Share of boot + first request allocations by phase: i4

| Phase | blog | casa | codetriage | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 3.4% | 1.6% | 2.3% | 2.3% | 3.4% | 3.5% | 0.8% | 2.8% |
| Bundler.setup | 10.1% | 5.8% | 8.3% | 7.7% | 9.9% | 10.1% | 2.5% | 8.3% |
| Bundler.require | 2.7% | 18.2% | 27.6% | 16.7% | 7.6% | 4.1% | 4.2% | 18.5% |
| Other requires (rails/all, config/application.rb) | 18.7% | 7.1% | 11.1% | 12.7% | 17.6% | 17.5% | 3.4% | 15.3% |
| Initializers (Rails) | 5.3% | 3.4% | 3.8% | 2.9% | 4.1% | 5.0% | 1.6% | 5.6% |
| Initializers (gems) | 0.3% | 0.8% | 1.0% | 1.6% | 0.4% | 0.6% | 0.2% | 0.2% |
| config/initializers | 0.0% | 0.2% | 0.5% | 0.5% | 0.3% | 0.1% | 0.1% | 4.5% |
| on_load hooks | 2.1% | 2.6% | 2.4% | 8.3% | 2.5% | 2.0% | 71.6% | 1.8% |
| Zeitwerk eager load | 13.4% | 7.9% | 3.4% | 12.1% | 5.3% | 13.7% | 5.3% | 5.0% |
| Framework eager_load! | 4.9% | 2.0% | 3.0% | 3.6% | 5.0% | 4.9% | 0.9% | 4.1% |
| TZInfo eager_load! | 35.2% | 16.7% | 24.2% | 24.3% | 35.6% | 35.9% | 7.9% | 29.5% |
| i18n load | 0.0% | 24.6% | 0.1% | 0.3% | 0.1% | 0.0% | 0.1% | 0.1% |
| Routes draw | 1.0% | 6.3% | 5.7% | 3.6% | 7.4% | 1.2% | 0.9% | 1.7% |
| Routes compile | 0.4% | 1.6% | 0.6% | 2.1% | 0.4% | 0.5% | 0.4% | 0.9% |
| Schema and columns | 0.1% | 0.1% | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 0.3% | 0.4% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.2% |
| Templates compile | 0.1% | 0.0% | 3.8% | 0.1% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 1.9% | 0.7% | 2.0% | 1.2% | 0.3% | 0.8% | 0.1% | 1.3% |
| **Total** | 1183 k | 2487 k | 1723 k | 1711 k | 1169 k | 1160 k | 5263 k | 1410 k |

#### Lazy work in the first request and first workload cycle (Ir / objects): i4

| App | attribute_methods | schema_load | db_connect | template_compile | callbacks_compile | on_load | One warm cycle (cycle 3) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 16 M / 3 k | 0 M / 0 k | 4 M / 1 k | 11 M / 2 k | 1 M / 0 k | 1 M / 0 k | 100 M |
| casa | 584 M / 61 k | 1 M / 0 k | 17 M / 1 k | 149 M / 18 k | 2 M / 0 k | 0 M / 0 k | 1252 M |
| codetriage | 101 M / 18 k | 0 M / 0 k | 4 M / 1 k | 429 M / 124 k | 1 M / 0 k | 1 M / 0 k | 81 M |
| hackatime | 245 M / 32 k | 0 M / 0 k | 5 M / 2 k | 6 M / 1 k | 2 M / 0 k | 1 M / 0 k | 340 M |
| pingcrm | 58 M / 10 k | 0 M / 0 k | 4 M / 1 k | 1 M / 0 k | 1 M / 0 k | 1 M / 0 k | 118 M |
| react-starter-kit | 19 M / 4 k | 0 M / 0 k | 4 M / 1 k | 2 M / 0 k | 1 M / 0 k | 1 M / 0 k | 73 M |
| redprints-cfp | 45 M / 9 k | 0 M / 0 k | 4 M / 1 k | 2 M / 0 k | 1 M / 0 k | 1 M / 0 k | 62 M |
| writebook | 159 M / 21 k | 0 M / 0 k | 12 M / 1 k | 35 M / 6 k | 4 M / 0 k | 0 M / 0 k | 305 M |

#### Boot to first request: im

| App | Boot Ir (A/A) | Boot objects (A/A) | GCs | First request Ir | First request objects | Cycle 1 / cycle 3 Ir | Models / routes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 5.06 G (0.019%) | 1130 k (0.002%) | 11 | 92 M | 24 k | 150 M / 70 M | 31 / 30 |
| hackatime | 7.57 G (4.506%) | 1661 k (0.000%) | 16 | 102 M | 23 k | 1801 M / 358 M | 53 / 243 |
| pingcrm | 5.14 G (0.010%) | 1137 k (0.013%) | 10 | 35 M | 4 k | 255 M / 106 M | 9 / 40 |
| react-starter-kit | 4.82 G (0.021%) | 1121 k (0.001%) | 10 | 59 M | 11 k | 155 M / 53 M | 31 / 43 |
| redprints-cfp | 16.18 G (1.118%) | 5142 k (0.002%) | 38 | 42 M | 5 k | 192 M / 67 M | 26 / 38 |
| writebook | 8.19 G (0.002%) | 1330 k (0.000%) | 14 | 89 M | 20 k | 971 M / 269 M | 21 / 108 |

#### Share of boot + first request instructions by phase: im

| Phase | blog | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 2.9% | 1.9% | 2.9% | 3.0% | 0.9% | 1.8% |
| Bundler.setup | 10.5% | 8.1% | 10.1% | 10.8% | 3.8% | 6.3% |
| Bundler.require | 2.5% | 17.4% | 7.5% | 5.1% | 5.6% | 17.0% |
| Other requires (rails/all, config/application.rb) | 27.1% | 17.7% | 23.6% | 21.4% | 5.7% | 27.8% |
| Initializers (Rails) | 3.9% | 2.1% | 4.4% | 5.1% | 2.5% | 5.1% |
| Initializers (gems) | 0.3% | 2.7% | 0.3% | 0.6% | 0.2% | 0.1% |
| config/initializers | 1.4% | 0.6% | 0.3% | 0.0% | 0.1% | 6.2% |
| on_load hooks | 2.7% | 8.0% | 4.2% | 2.5% | 60.3% | 3.2% |
| Zeitwerk eager load | 13.2% | 10.8% | 4.9% | 13.9% | 9.0% | 4.6% |
| Framework eager_load! | 8.4% | 7.6% | 8.8% | 8.9% | 1.9% | 10.0% |
| TZInfo eager_load! | 24.3% | 16.1% | 24.0% | 26.2% | 8.0% | 14.9% |
| i18n load | 0.0% | 0.2% | 0.2% | 0.0% | 0.1% | 0.1% |
| Routes draw | 0.6% | 3.3% | 7.8% | 0.7% | 0.9% | 0.9% |
| Routes compile | 0.4% | 2.2% | 0.5% | 0.5% | 0.7% | 0.8% |
| Schema and columns | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.1% |
| Templates compile | 0.1% | 0.1% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 1.4% | 1.2% | 0.7% | 1.1% | 0.2% | 0.8% |
| **Total** | 5.15 G | 7.67 G | 5.18 G | 4.88 G | 16.22 G | 8.28 G |

#### Share of boot + first request allocations by phase: im

| Phase | blog | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 2.8% | 1.9% | 2.9% | 2.9% | 0.6% | 2.4% |
| Bundler.setup | 10.0% | 7.6% | 9.8% | 10.0% | 2.5% | 8.3% |
| Bundler.require | 2.7% | 16.9% | 7.3% | 3.8% | 4.3% | 16.7% |
| Other requires (rails/all, config/application.rb) | 18.8% | 12.7% | 17.6% | 17.6% | 3.4% | 15.6% |
| Initializers (Rails) | 5.3% | 2.8% | 4.1% | 5.0% | 1.6% | 5.7% |
| Initializers (gems) | 0.3% | 1.6% | 0.4% | 0.6% | 0.2% | 0.2% |
| config/initializers | 0.0% | 0.5% | 0.3% | 0.0% | 0.1% | 4.6% |
| on_load hooks | 2.1% | 8.2% | 2.5% | 2.0% | 71.6% | 1.9% |
| Zeitwerk eager load | 13.4% | 12.0% | 5.3% | 13.7% | 5.2% | 5.1% |
| Framework eager_load! | 5.0% | 3.6% | 5.0% | 4.9% | 0.9% | 4.3% |
| TZInfo eager_load! | 36.0% | 24.7% | 36.4% | 36.7% | 8.1% | 30.8% |
| i18n load | 0.0% | 0.3% | 0.1% | 0.1% | 0.1% | 0.1% |
| Routes draw | 1.0% | 3.6% | 7.4% | 1.2% | 0.9% | 1.8% |
| Routes compile | 0.4% | 2.3% | 0.5% | 0.6% | 0.5% | 1.0% |
| Schema and columns | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.2% |
| Templates compile | 0.1% | 0.1% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 1.7% | 1.2% | 0.3% | 0.8% | 0.1% | 1.3% |
| **Total** | 1154 k | 1684 k | 1140 k | 1132 k | 5147 k | 1350 k |

#### Lazy work in the first request and first workload cycle (Ir / objects): im

| App | attribute_methods | schema_load | db_connect | template_compile | callbacks_compile | on_load | One warm cycle (cycle 3) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 16 M / 3 k | 0 M / 0 k | 4 M / 1 k | 10 M / 2 k | 1 M / 0 k | 1 M / 0 k | 70 M |
| hackatime | 173 M / 30 k | 0 M / 0 k | 5 M / 2 k | 6 M / 1 k | 2 M / 0 k | 1 M / 0 k | 358 M |
| pingcrm | 57 M / 9 k | 0 M / 0 k | 4 M / 1 k | 1 M / 0 k | 1 M / 0 k | 1 M / 0 k | 106 M |
| react-starter-kit | 19 M / 4 k | 0 M / 0 k | 4 M / 1 k | 2 M / 0 k | 1 M / 0 k | 1 M / 0 k | 53 M |
| redprints-cfp | 44 M / 8 k | 0 M / 0 k | 4 M / 1 k | 2 M / 0 k | 1 M / 0 k | 1 M / 0 k | 67 M |
| writebook | 117 M / 20 k | 0 M / 0 k | 7 M / 1 k | 33 M / 6 k | 3 M / 0 k | 0 M / 0 k | 269 M |

#### Boot to first request: y4

| App | Boot Ir (A/A) | Boot objects (A/A) | GCs | First request Ir | First request objects | Cycle 1 / cycle 3 Ir | Models / routes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 5.55 G (0.026%) | 1156 k (0.001%) | 22 | 164 M | 28 k | 699 M / 731 M | 31 / 30 |
| casa | 31.54 G (0.009%) | 2460 k (0.000%) | 28 | 294 M | 28 k | 7125 M / 1573 M | 86 / 317 |
| codetriage | 7.76 G (0.041%) | 1618 k (0.000%) | 25 | 1149 M | 106 k | 1290 M / 329 M | 20 / 72 |
| hackatime | 8.22 G (0.016%) | 1688 k (0.000%) | 25 | 197 M | 23 k | 4561 M / 702 M | 53 / 243 |
| pingcrm | 5.60 G (0.024%) | 1165 k (0.000%) | 23 | 34 M | 4 k | 1062 M / 535 M | 9 / 40 |
| react-starter-kit | 5.31 G (0.002%) | 1149 k (0.000%) | 23 | 64 M | 11 k | 450 M / 685 M | 31 / 43 |
| redprints-cfp | 17.27 G (0.020%) | 5257 k (0.000%) | 42 | 44 M | 6 k | 711 M / 509 M | 26 / 38 |
| writebook | 14.81 G (0.010%) | 1388 k (0.000%) | 23 | 166 M | 22 k | 4151 M / 559 M | 21 / 108 |

#### Share of boot + first request instructions by phase: y4

| Phase | blog | casa | codetriage | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 4.0% | 0.7% | 2.6% | 2.7% | 4.1% | 4.3% | 1.3% | 1.5% |
| Bundler.setup | 11.4% | 2.4% | 8.5% | 8.4% | 11.2% | 11.9% | 4.1% | 4.2% |
| Bundler.require | 2.5% | 33.0% | 26.0% | 17.7% | 8.4% | 4.7% | 5.9% | 13.8% |
| Other requires (rails/all, config/application.rb) | 27.1% | 20.9% | 14.4% | 19.0% | 24.6% | 22.7% | 6.9% | 36.0% |
| Initializers (Rails) | 5.5% | 3.7% | 2.7% | 2.0% | 2.8% | 4.9% | 1.8% | 7.4% |
| Initializers (gems) | 0.2% | 0.7% | 0.7% | 1.3% | 0.3% | 0.4% | 0.3% | 0.2% |
| config/initializers | 0.0% | 0.4% | 0.4% | 0.5% | 0.3% | 0.0% | 0.1% | 7.8% |
| on_load hooks | 2.6% | 4.0% | 2.9% | 8.2% | 2.8% | 2.5% | 59.8% | 3.4% |
| Zeitwerk eager load | 13.0% | 5.8% | 4.7% | 10.7% | 4.2% | 13.9% | 8.3% | 4.6% |
| Framework eager_load! | 4.9% | 5.8% | 3.2% | 4.3% | 6.6% | 5.2% | 1.9% | 8.9% |
| TZInfo eager_load! | 24.9% | 4.3% | 15.3% | 18.4% | 25.6% | 27.2% | 7.6% | 8.8% |
| i18n load | 0.0% | 14.4% | 0.0% | 0.2% | 0.0% | 0.0% | 0.1% | 0.1% |
| Routes draw | 0.6% | 2.4% | 5.2% | 2.4% | 8.2% | 0.7% | 0.8% | 1.2% |
| Routes compile | 0.3% | 0.5% | 0.4% | 1.9% | 0.4% | 0.5% | 0.6% | 1.0% |
| Schema and columns | 0.1% | 0.1% | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 1.1% | 0.3% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 0.4% |
| Templates compile | 0.1% | 0.0% | 7.2% | 0.1% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 1.7% | 0.5% | 4.8% | 2.2% | 0.6% | 1.1% | 0.2% | 0.6% |
| **Total** | 5.71 G | 31.83 G | 8.91 G | 8.42 G | 5.64 G | 5.38 G | 17.31 G | 14.98 G |

#### Share of boot + first request allocations by phase: y4

| Phase | blog | casa | codetriage | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 3.4% | 1.6% | 2.3% | 2.3% | 3.4% | 3.5% | 0.8% | 2.8% |
| Bundler.setup | 10.1% | 5.8% | 8.3% | 7.7% | 9.9% | 10.1% | 2.5% | 8.3% |
| Bundler.require | 2.7% | 18.2% | 27.6% | 16.7% | 7.6% | 4.1% | 4.2% | 18.5% |
| Other requires (rails/all, config/application.rb) | 18.7% | 7.1% | 11.1% | 12.7% | 17.6% | 17.5% | 3.4% | 15.3% |
| Initializers (Rails) | 5.3% | 3.4% | 3.8% | 2.9% | 4.1% | 5.0% | 1.6% | 5.6% |
| Initializers (gems) | 0.3% | 0.8% | 1.0% | 1.6% | 0.4% | 0.6% | 0.2% | 0.2% |
| config/initializers | 0.0% | 0.2% | 0.5% | 0.5% | 0.3% | 0.1% | 0.1% | 4.5% |
| on_load hooks | 2.1% | 2.6% | 2.4% | 8.3% | 2.5% | 2.0% | 71.6% | 1.8% |
| Zeitwerk eager load | 13.4% | 7.9% | 3.4% | 12.1% | 5.3% | 13.7% | 5.3% | 5.0% |
| Framework eager_load! | 4.9% | 2.0% | 3.0% | 3.6% | 5.0% | 4.9% | 0.9% | 4.1% |
| TZInfo eager_load! | 35.2% | 16.7% | 24.2% | 24.3% | 35.6% | 35.9% | 7.9% | 29.5% |
| i18n load | 0.0% | 24.6% | 0.1% | 0.3% | 0.1% | 0.0% | 0.1% | 0.1% |
| Routes draw | 1.0% | 6.3% | 5.7% | 3.6% | 7.4% | 1.2% | 0.9% | 1.7% |
| Routes compile | 0.4% | 1.6% | 0.6% | 2.1% | 0.4% | 0.5% | 0.4% | 0.9% |
| Schema and columns | 0.1% | 0.1% | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 0.3% | 0.4% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.2% |
| Templates compile | 0.1% | 0.0% | 3.8% | 0.1% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 1.9% | 0.7% | 2.0% | 1.2% | 0.3% | 0.8% | 0.1% | 1.3% |
| **Total** | 1183 k | 2487 k | 1723 k | 1711 k | 1169 k | 1160 k | 5263 k | 1410 k |

#### Lazy work in the first request and first workload cycle (Ir / objects): y4

| App | attribute_methods | schema_load | db_connect | template_compile | callbacks_compile | on_load | One warm cycle (cycle 3) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 65 M / 3 k | 0 M / 0 k | 4 M / 1 k | 21 M / 2 k | 3 M / 0 k | 1 M / 0 k | 731 M |
| casa | 551 M / 61 k | 1 M / 0 k | 17 M / 1 k | 243 M / 18 k | 10 M / 0 k | 0 M / 0 k | 1573 M |
| codetriage | 148 M / 18 k | 0 M / 0 k | 7 M / 1 k | 862 M / 124 k | 6 M / 0 k | 23 M / 0 k | 329 M |
| hackatime | 336 M / 32 k | 0 M / 0 k | 5 M / 2 k | 6 M / 1 k | 11 M / 0 k | 1 M / 0 k | 702 M |
| pingcrm | 114 M / 10 k | 0 M / 0 k | 4 M / 1 k | 1 M / 0 k | 1 M / 0 k | 1 M / 0 k | 535 M |
| react-starter-kit | 72 M / 4 k | 0 M / 0 k | 4 M / 1 k | 2 M / 0 k | 1 M / 0 k | 1 M / 0 k | 685 M |
| redprints-cfp | 94 M / 9 k | 0 M / 0 k | 4 M / 1 k | 2 M / 0 k | 1 M / 0 k | 1 M / 0 k | 509 M |
| writebook | 229 M / 21 k | 0 M / 0 k | 12 M / 1 k | 134 M / 6 k | 40 M / 0 k | 0 M / 0 k | 559 M |

#### Boot to first request: zm

| App | Boot Ir (A/A) | Boot objects (A/A) | GCs | First request Ir | First request objects | Cycle 1 / cycle 3 Ir | Models / routes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 5.10 G (0.112%) | 1130 k (0.000%) | 10 | 472 M | 24 k | 2101 M / 1703 M | 31 / 30 |
| hackatime | 7.90 G (4.556%) | 1661 k (0.000%) | 15 | 634 M | 23 k | 9735 M / 2688 M | 53 / 243 |
| pingcrm | 5.13 G (0.423%) | 1137 k (0.000%) | 11 | 48 M | 4 k | 3342 M / 978 M | 9 / 40 |
| react-starter-kit | 4.84 G (0.001%) | 1121 k (0.000%) | 10 | 128 M | 11 k | 1674 M / 795 M | 31 / 43 |
| redprints-cfp | 16.04 G (0.118%) | 5142 k (0.002%) | 40 | 79 M | 6 k | 2653 M / 970 M | 26 / 38 |
| writebook | 8.18 G (0.059%) | 1330 k (0.001%) | 15 | 476 M | 20 k | 8588 M / 1359 M | 21 / 108 |

#### Share of boot + first request instructions by phase: zm

| Phase | blog | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 2.7% | 1.8% | 2.9% | 3.0% | 0.9% | 1.7% |
| Bundler.setup | 9.7% | 7.2% | 10.1% | 10.7% | 3.7% | 6.0% |
| Bundler.require | 3.4% | 14.9% | 7.3% | 5.0% | 5.6% | 16.2% |
| Other requires (rails/all, config/application.rb) | 25.7% | 17.0% | 25.1% | 20.9% | 5.9% | 26.6% |
| Initializers (Rails) | 4.7% | 3.0% | 2.8% | 5.3% | 2.5% | 5.5% |
| Initializers (gems) | 0.2% | 1.2% | 0.3% | 0.4% | 0.2% | 0.1% |
| config/initializers | 0.0% | 0.6% | 0.3% | 0.0% | 0.1% | 5.4% |
| on_load hooks | 2.5% | 8.8% | 2.9% | 2.5% | 59.7% | 2.8% |
| Zeitwerk eager load | 13.0% | 14.5% | 6.0% | 13.6% | 8.5% | 4.4% |
| Framework eager_load! | 6.3% | 4.0% | 9.5% | 8.7% | 2.0% | 8.5% |
| TZInfo eager_load! | 22.4% | 15.1% | 24.0% | 25.8% | 8.7% | 15.5% |
| i18n load | 0.0% | 0.2% | 0.0% | 0.0% | 0.1% | 0.1% |
| Routes draw | 0.6% | 2.5% | 7.7% | 0.8% | 0.9% | 1.0% |
| Routes compile | 0.4% | 1.9% | 0.4% | 0.7% | 0.7% | 0.7% |
| Schema and columns | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 2.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.7% |
| Templates compile | 0.7% | 0.5% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 5.7% | 6.5% | 0.9% | 2.4% | 0.4% | 4.7% |
| **Total** | 5.57 G | 8.53 G | 5.18 G | 4.96 G | 16.12 G | 8.66 G |

#### Share of boot + first request allocations by phase: zm

| Phase | blog | hackatime | pingcrm | react-starter-kit | redprints-cfp | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 2.8% | 1.9% | 2.9% | 2.9% | 0.6% | 2.4% |
| Bundler.setup | 10.0% | 7.6% | 9.8% | 10.0% | 2.5% | 8.3% |
| Bundler.require | 2.7% | 16.9% | 7.3% | 3.8% | 4.3% | 16.7% |
| Other requires (rails/all, config/application.rb) | 18.7% | 12.7% | 17.6% | 17.5% | 3.4% | 15.6% |
| Initializers (Rails) | 5.3% | 2.8% | 4.1% | 5.0% | 1.6% | 5.7% |
| Initializers (gems) | 0.3% | 1.6% | 0.4% | 0.6% | 0.2% | 0.2% |
| config/initializers | 0.0% | 0.5% | 0.3% | 0.0% | 0.1% | 4.6% |
| on_load hooks | 2.1% | 8.2% | 2.5% | 2.0% | 71.6% | 1.9% |
| Zeitwerk eager load | 13.4% | 12.0% | 5.3% | 13.7% | 5.2% | 5.1% |
| Framework eager_load! | 5.0% | 3.6% | 5.0% | 4.9% | 0.9% | 4.3% |
| TZInfo eager_load! | 36.0% | 24.7% | 36.4% | 36.7% | 8.1% | 30.8% |
| i18n load | 0.0% | 0.3% | 0.1% | 0.1% | 0.1% | 0.1% |
| Routes draw | 1.0% | 3.6% | 7.4% | 1.2% | 0.9% | 1.8% |
| Routes compile | 0.4% | 2.3% | 0.5% | 0.6% | 0.5% | 1.0% |
| Schema and columns | 0.1% | 0.1% | 0.0% | 0.1% | 0.0% | 0.1% |
| Attribute methods | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.2% |
| Templates compile | 0.1% | 0.1% | 0.0% | 0.0% | 0.0% | 0.0% |
| Callback chains compile | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| First request (rest) | 1.7% | 1.2% | 0.3% | 0.8% | 0.1% | 1.3% |
| **Total** | 1154 k | 1684 k | 1141 k | 1132 k | 5147 k | 1351 k |

#### Lazy work in the first request and first workload cycle (Ir / objects): zm

| App | attribute_methods | schema_load | db_connect | template_compile | callbacks_compile | on_load | One warm cycle (cycle 3) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 113 M / 3 k | 0 M / 0 k | 5 M / 1 k | 87 M / 2 k | 9 M / 0 k | 1 M / 0 k | 1703 M |
| hackatime | 477 M / 30 k | 0 M / 0 k | 8 M / 2 k | 46 M / 1 k | 38 M / 0 k | 24 M / 0 k | 2688 M |
| pingcrm | 224 M / 9 k | 1 M / 0 k | 5 M / 1 k | 1 M / 0 k | 10 M / 0 k | 9 M / 0 k | 978 M |
| react-starter-kit | 126 M / 4 k | 0 M / 0 k | 5 M / 1 k | 2 M / 0 k | 24 M / 0 k | 1 M / 0 k | 795 M |
| redprints-cfp | 191 M / 8 k | 0 M / 0 k | 4 M / 1 k | 7 M / 0 k | 15 M / 0 k | 4 M / 0 k | 970 M |
| writebook | 377 M / 20 k | 1 M / 0 k | 8 M / 1 k | 120 M / 6 k | 34 M / 0 k | 0 M / 0 k | 1359 M |

#### Private dirty per worker after 2,000 requests (MB; mean of reps, rep spread in brackets)

| App | Config | Worker RSS (plain) | plain | warmup | prefork | warmup − plain | prefork − plain |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | i4 | 143 | 69.3 [1.0] | 57.6 [4.7] | 37.0 [3.2] | -11.8 | -32.3 |
| blog | im | 132 | 65.5 [1.7] | 67.2 [1.8] | – | +1.7 | – |
| blog | y4 | 176 | 105.1 [0.6] | 94.8 [5.6] | – | -10.3 | – |
| blog | zm | 161 | 97.2 [2.6] | 101.9 [3.8] | – | +4.7 | – |
| casa | i4 | 281 | 166.0 [0.3] | 135.1 [0.6] | – | -30.9 | – |
| codetriage | i4 | 219 | 118.9 [0.2] | 86.9 [28.5] | 56.6 [18.8] | -32.0 | -62.3 |
| codetriage | y4 | 267 | 171.2 [5.7] | 125.4 [0.4] | – | -45.8 | – |
| hackatime | i4 | 232 | 135.7 [3.3] | 107.6 [5.5] | 62.7 [0.2] | -28.1 | -73.0 |
| hackatime | im | 191 | 100.5 [4.0] | 91.5 [0.1] | – | -8.9 | – |
| hackatime | y4 | 283 | 192.1 [1.0] | 170.5 [11.1] | – | -21.6 | – |
| hackatime | zm | 237 | 156.3 [1.8] | 144.3 [0.1] | – | -12.0 | – |
| pingcrm | i4 | 149 | 67.4 [0.2] | 55.1 [0.1] | 39.1 [1.7] | -12.3 | -28.3 |
| pingcrm | im | 136 | 64.1 [2.5] | 65.3 [0.7] | – | +1.2 | – |
| pingcrm | y4 | 181 | 102.4 [1.7] | 94.1 [6.8] | – | -8.4 | – |
| pingcrm | zm | 160 | 93.5 [1.5] | 97.2 [1.2] | – | +3.7 | – |
| react-starter-kit | i4 | 153 | 83.0 [1.1] | 57.0 [18.2] | 44.2 [1.7] | -26.1 | -38.8 |
| react-starter-kit | im | 122 | 61.6 [1.8] | 59.3 [1.7] | – | -2.3 | – |
| react-starter-kit | y4 | 178 | 111.5 [1.1] | 79.2 [4.6] | – | -32.3 | – |
| react-starter-kit | zm | 141 | 86.0 [1.3] | 87.9 [0.4] | – | +1.9 | – |
| redprints-cfp | i4 | 174 | 90.9 [2.6] | 66.4 [0.8] | 47.1 [0.3] | -24.6 | -43.8 |
| redprints-cfp | im | 151 | 73.6 [10.3] | 78.3 [1.9] | – | +4.7 | – |
| redprints-cfp | y4 | 202 | 126.9 [0.7] | 103.6 [0.7] | – | -23.3 | – |
| redprints-cfp | zm | 182 | 112.4 [3.5] | 107.7 [2.9] | – | -4.7 | – |
| writebook | i4 | 174 | 92.8 [0.9] | 75.0 [0.0] | 54.9 [0.8] | -17.8 | -37.9 |
| writebook | im | 157 | 77.1 [4.1] | 82.6 [2.0] | – | +5.5 | – |
| writebook | y4 | 226 | 146.7 [3.9] | 128.4 [1.6] | – | -18.3 | – |
| writebook | zm | 187 | 112.8 [1.2] | 123.5 [1.3] | – | +10.7 | – |

#### Copy-on-write: per worker after 1,000 and 2,000 requests (MB, mean over workers)

| App | Config | Arm | Rep | Master RSS | Worker RSS | Worker PSS | Private dirty at boot | after 1,000 | after 2,000 | Ruby heap | malloc main | other anon | JIT code |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | i4 | plain | 1 | 155.9 | 142.3 | 81.4 | 4.9 | 67.9 | 68.8 | 20.5 | 34.9 | 13.2 | 0.0 |
| blog | i4 | plain | 2 | 156.1 | 142.7 | 82.5 | 4.9 | 68.9 | 69.9 | 20.8 | 35.4 | 13.5 | 0.0 |
| casa | i4 | plain | 1 | 229.8 | 281.0 | 187.3 | 3.3 | 165.2 | 166.2 | 48.6 | 54.0 | 63.4 | 0.0 |
| casa | i4 | plain | 2 | 229.6 | 280.3 | 188.0 | 2.8 | 165.2 | 165.8 | 48.8 | 53.7 | 63.2 | 0.0 |
| codetriage | i4 | plain | 1 | 182.6 | 218.6 | 137.5 | 3.3 | 118.3 | 118.8 | 35.5 | 43.4 | 39.6 | 0.0 |
| codetriage | i4 | plain | 2 | 182.6 | 218.5 | 137.4 | 3.8 | 118.4 | 119.0 | 35.5 | 43.5 | 39.6 | 0.0 |
| hackatime | i4 | plain | 1 | 214.1 | 233.2 | 154.8 | 5.5 | 136.8 | 137.3 | 41.4 | 56.3 | 39.4 | 0.0 |
| hackatime | i4 | plain | 2 | 213.9 | 230.3 | 151.5 | 2.7 | 133.3 | 134.0 | 43.8 | 53.7 | 36.4 | 0.0 |
| pingcrm | i4 | plain | 1 | 162.7 | 148.9 | 81.5 | 6.8 | 66.4 | 67.5 | 18.9 | 35.0 | 13.4 | 0.0 |
| pingcrm | i4 | plain | 2 | 161.0 | 148.5 | 81.3 | 7.5 | 66.4 | 67.3 | 19.3 | 34.3 | 13.5 | 0.0 |
| react-starter-kit | i4 | plain | 1 | 128.2 | 152.7 | 94.9 | 3.0 | 81.9 | 82.5 | 21.1 | 30.1 | 31.1 | 0.0 |
| react-starter-kit | i4 | plain | 2 | 128.3 | 152.6 | 95.7 | 3.3 | 83.1 | 83.6 | 20.9 | 31.3 | 31.2 | 0.0 |
| redprints-cfp | i4 | plain | 1 | 165.7 | 173.1 | 105.1 | 4.8 | 88.8 | 89.6 | 33.3 | 39.5 | 16.6 | 0.0 |
| redprints-cfp | i4 | plain | 2 | 165.8 | 174.3 | 107.6 | 4.0 | 91.5 | 92.2 | 35.0 | 40.1 | 17.0 | 0.0 |
| writebook | i4 | plain | 1 | 176.3 | 173.9 | 107.1 | 2.6 | 90.7 | 92.4 | 27.0 | 41.2 | 23.9 | 0.0 |
| writebook | i4 | plain | 2 | 181.7 | 173.8 | 107.8 | 2.8 | 92.9 | 93.2 | 30.1 | 44.1 | 18.7 | 0.0 |
| blog | i4 | prefork | 1 | 153.1 | 139.0 | 57.1 | 11.0 | 37.6 | 38.6 | 6.0 | 19.3 | 13.3 | 0.0 |
| blog | i4 | prefork | 2 | 152.5 | 140.2 | 54.8 | 5.1 | 34.2 | 35.4 | 6.5 | 14.8 | 14.1 | 0.0 |
| codetriage | i4 | prefork | 1 | 181.8 | 207.7 | 93.0 | 3.5 | 65.3 | 66.0 | 11.0 | 17.7 | 37.2 | 0.0 |
| codetriage | i4 | prefork | 2 | 181.7 | 188.6 | 74.2 | 3.4 | 46.1 | 47.1 | 10.3 | 18.0 | 18.7 | 0.0 |
| hackatime | i4 | prefork | 1 | 208.4 | 214.8 | 91.6 | 3.2 | 61.3 | 62.6 | 9.4 | 21.4 | 31.6 | 0.0 |
| hackatime | i4 | prefork | 2 | 208.8 | 215.6 | 91.6 | 3.2 | 61.5 | 62.8 | 9.9 | 21.2 | 31.6 | 0.0 |
| pingcrm | i4 | prefork | 1 | 157.2 | 146.7 | 58.0 | 4.8 | 37.4 | 38.2 | 6.0 | 17.9 | 14.3 | 0.0 |
| pingcrm | i4 | prefork | 2 | 157.5 | 145.4 | 60.2 | 4.8 | 35.9 | 40.0 | 6.1 | 20.8 | 12.9 | 0.0 |
| react-starter-kit | i4 | prefork | 1 | 127.1 | 139.5 | 62.6 | 3.5 | 43.8 | 45.1 | 5.8 | 19.3 | 19.9 | 0.0 |
| react-starter-kit | i4 | prefork | 2 | 128.2 | 140.8 | 61.7 | 3.4 | 42.7 | 43.4 | 6.1 | 16.1 | 21.2 | 0.0 |
| redprints-cfp | i4 | prefork | 1 | 156.0 | 171.3 | 71.1 | 5.0 | 46.7 | 47.3 | 7.1 | 15.7 | 24.4 | 0.0 |
| redprints-cfp | i4 | prefork | 2 | 155.5 | 171.0 | 70.9 | 5.2 | 46.3 | 47.0 | 7.1 | 15.8 | 24.0 | 0.0 |
| writebook | i4 | prefork | 1 | 172.2 | 170.7 | 76.8 | 3.5 | 54.1 | 55.3 | 9.3 | 25.7 | 20.2 | 0.0 |
| writebook | i4 | prefork | 2 | 173.2 | 169.9 | 75.9 | 3.4 | 53.6 | 54.5 | 9.7 | 25.8 | 19.0 | 0.0 |
| blog | i4 | warmup | 1 | 147.1 | 142.6 | 70.6 | 6.6 | 54.1 | 55.2 | 12.4 | 25.1 | 17.5 | 0.0 |
| blog | i4 | warmup | 2 | 147.0 | 142.9 | 74.6 | 13.8 | 59.0 | 59.9 | 12.0 | 29.8 | 18.0 | 0.0 |
| casa | i4 | warmup | 1 | 201.9 | 261.9 | 159.5 | 3.1 | 134.0 | 134.8 | 30.6 | 41.2 | 62.9 | 0.0 |
| casa | i4 | warmup | 2 | 201.6 | 262.4 | 159.5 | 3.1 | 134.7 | 135.4 | 31.8 | 41.3 | 62.2 | 0.0 |
| codetriage | i4 | warmup | 1 | 176.0 | 196.7 | 96.3 | 3.2 | 71.7 | 72.6 | 20.3 | 29.8 | 22.2 | 0.0 |
| codetriage | i4 | warmup | 2 | 174.7 | 216.7 | 122.4 | 15.9 | 100.6 | 101.1 | 19.9 | 38.5 | 42.3 | 0.0 |
| hackatime | i4 | warmup | 1 | 200.1 | 225.1 | 127.3 | 6.0 | 104.0 | 104.8 | 27.1 | 38.8 | 38.8 | 0.0 |
| hackatime | i4 | warmup | 2 | 201.5 | 229.9 | 132.7 | 7.9 | 109.7 | 110.4 | 27.7 | 39.6 | 42.8 | 0.0 |
| pingcrm | i4 | warmup | 1 | 153.3 | 148.4 | 71.5 | 4.6 | 54.0 | 55.1 | 12.5 | 24.7 | 17.6 | 0.0 |
| pingcrm | i4 | warmup | 2 | 152.4 | 148.6 | 72.5 | 4.7 | 54.3 | 55.2 | 12.5 | 24.7 | 17.8 | 0.0 |
| react-starter-kit | i4 | warmup | 1 | 122.4 | 134.1 | 63.5 | 3.1 | 46.1 | 47.8 | 9.9 | 21.0 | 16.7 | 0.0 |
| react-starter-kit | i4 | warmup | 2 | 122.3 | 152.3 | 81.7 | 3.2 | 65.6 | 66.1 | 10.3 | 20.2 | 35.4 | 0.0 |
| redprints-cfp | i4 | warmup | 1 | 152.2 | 172.4 | 86.1 | 5.0 | 65.5 | 65.9 | 13.1 | 25.3 | 27.4 | 0.0 |
| redprints-cfp | i4 | warmup | 2 | 152.1 | 172.9 | 87.0 | 4.9 | 66.2 | 66.8 | 13.2 | 25.4 | 28.0 | 0.0 |
| writebook | i4 | warmup | 1 | 166.0 | 171.4 | 92.7 | 3.3 | 74.1 | 75.0 | 20.2 | 31.9 | 22.7 | 0.0 |
| writebook | i4 | warmup | 2 | 166.3 | 171.7 | 92.7 | 3.1 | 74.2 | 75.0 | 20.7 | 31.8 | 22.3 | 0.0 |
| blog | im | plain | 1 | 143.7 | 132.2 | 76.3 | 2.5 | 63.8 | 64.6 | 19.7 | 29.6 | 15.2 | 0.0 |
| blog | im | plain | 2 | 143.8 | 132.8 | 78.6 | 4.3 | 65.5 | 66.4 | 20.4 | 31.0 | 14.9 | 0.0 |
| hackatime | im | plain | 1 | 183.5 | 187.8 | 114.9 | 2.7 | 97.4 | 98.4 | 34.2 | 42.0 | 22.1 | 0.0 |
| hackatime | im | plain | 2 | 188.7 | 195.1 | 119.5 | 2.6 | 101.8 | 102.5 | 34.3 | 42.4 | 25.6 | 0.0 |
| pingcrm | im | plain | 1 | 143.4 | 134.5 | 75.1 | 4.5 | 62.2 | 62.8 | 19.3 | 28.7 | 14.7 | 0.0 |
| pingcrm | im | plain | 2 | 145.9 | 136.7 | 77.6 | 4.1 | 64.7 | 65.4 | 19.4 | 30.2 | 15.6 | 0.0 |
| react-starter-kit | im | plain | 1 | 116.3 | 122.0 | 72.7 | 2.4 | 62.0 | 62.5 | 18.7 | 29.1 | 14.7 | 0.0 |
| react-starter-kit | im | plain | 2 | 118.2 | 121.6 | 71.2 | 3.7 | 60.0 | 60.7 | 18.5 | 27.6 | 14.5 | 0.0 |
| redprints-cfp | im | plain | 1 | 145.0 | 146.2 | 82.5 | 4.3 | 68.1 | 68.4 | 26.0 | 31.3 | 11.0 | 0.0 |
| redprints-cfp | im | plain | 2 | 144.9 | 155.8 | 92.5 | 6.2 | 78.2 | 78.8 | 26.0 | 32.7 | 19.9 | 0.0 |
| writebook | im | plain | 1 | 162.1 | 159.4 | 94.3 | 3.3 | 78.5 | 79.1 | 25.5 | 34.0 | 19.4 | 0.0 |
| writebook | im | plain | 2 | 159.5 | 155.5 | 89.6 | 2.3 | 74.2 | 75.0 | 23.8 | 34.3 | 16.8 | 0.0 |
| blog | im | warmup | 1 | 143.1 | 148.1 | 81.0 | 3.2 | 65.7 | 66.3 | 12.9 | 21.1 | 32.2 | 0.0 |
| blog | im | warmup | 2 | 142.1 | 149.6 | 83.5 | 3.3 | 67.2 | 68.1 | 13.4 | 20.1 | 34.5 | 0.0 |
| hackatime | im | warmup | 1 | 186.1 | 200.4 | 111.7 | 3.3 | 91.0 | 91.5 | 29.3 | 32.1 | 29.9 | 0.0 |
| hackatime | im | warmup | 2 | 180.9 | 197.3 | 111.2 | 3.2 | 91.0 | 91.6 | 29.3 | 33.0 | 29.1 | 0.0 |
| pingcrm | im | warmup | 1 | 144.0 | 148.4 | 79.6 | 4.6 | 64.3 | 64.9 | 11.9 | 21.6 | 31.2 | 0.0 |
| pingcrm | im | warmup | 2 | 142.5 | 148.5 | 80.5 | 4.7 | 65.1 | 65.6 | 12.1 | 21.8 | 31.6 | 0.0 |
| react-starter-kit | im | warmup | 1 | 117.3 | 133.7 | 72.0 | 3.2 | 58.1 | 58.5 | 10.3 | 18.8 | 29.3 | 0.0 |
| react-starter-kit | im | warmup | 2 | 117.2 | 135.3 | 73.5 | 3.1 | 59.8 | 60.2 | 9.7 | 19.2 | 31.1 | 0.0 |
| redprints-cfp | im | warmup | 1 | 144.1 | 172.4 | 94.8 | 5.0 | 76.9 | 77.4 | 11.4 | 22.9 | 43.0 | 0.0 |
| redprints-cfp | im | warmup | 2 | 144.0 | 175.3 | 96.8 | 4.7 | 78.8 | 79.3 | 11.7 | 21.9 | 45.5 | 0.0 |
| writebook | im | warmup | 1 | 156.7 | 172.8 | 100.0 | 3.1 | 82.7 | 83.6 | 20.4 | 28.8 | 34.1 | 0.0 |
| writebook | im | warmup | 2 | 159.0 | 171.2 | 98.1 | 3.2 | 80.8 | 81.6 | 20.4 | 28.7 | 32.3 | 0.0 |
| blog | y4 | plain | 1 | 156.4 | 175.9 | 116.8 | 5.3 | 102.1 | 104.8 | 20.6 | 39.1 | 37.9 | 7.0 |
| blog | y4 | plain | 2 | 156.4 | 176.1 | 117.6 | 5.8 | 102.7 | 105.4 | 20.8 | 38.8 | 38.6 | 7.0 |
| codetriage | y4 | plain | 1 | 183.1 | 264.4 | 186.3 | 5.1 | 163.7 | 168.4 | 35.7 | 48.6 | 72.9 | 10.8 |
| codetriage | y4 | plain | 2 | 182.9 | 268.9 | 191.4 | 5.7 | 169.6 | 174.0 | 36.3 | 49.3 | 77.4 | 10.7 |
| hackatime | y4 | plain | 1 | 214.3 | 284.2 | 208.6 | 4.1 | 186.7 | 192.6 | 42.7 | 59.3 | 78.6 | 11.8 |
| hackatime | y4 | plain | 2 | 214.6 | 282.6 | 207.7 | 4.0 | 185.7 | 191.5 | 44.5 | 60.0 | 75.0 | 11.8 |
| pingcrm | y4 | plain | 1 | 161.7 | 181.2 | 116.5 | 7.9 | 100.8 | 103.3 | 19.3 | 39.0 | 38.1 | 6.6 |
| pingcrm | y4 | plain | 2 | 163.9 | 180.8 | 115.1 | 8.0 | 99.6 | 101.6 | 18.9 | 38.8 | 37.1 | 6.6 |
| react-starter-kit | y4 | plain | 1 | 128.9 | 177.9 | 122.5 | 5.1 | 109.2 | 111.0 | 21.4 | 34.8 | 49.4 | 5.2 |
| react-starter-kit | y4 | plain | 2 | 128.9 | 177.6 | 123.4 | 5.7 | 110.2 | 112.0 | 21.4 | 35.8 | 49.4 | 5.2 |
| redprints-cfp | y4 | plain | 1 | 166.0 | 202.3 | 140.6 | 5.8 | 125.6 | 126.6 | 34.8 | 47.6 | 38.2 | 5.9 |
| redprints-cfp | y4 | plain | 2 | 166.2 | 202.6 | 141.2 | 5.4 | 126.3 | 127.3 | 34.9 | 48.0 | 38.3 | 5.9 |
| writebook | y4 | plain | 1 | 182.6 | 221.8 | 158.4 | 2.8 | 142.2 | 144.8 | 30.8 | 48.1 | 55.2 | 10.5 |
| writebook | y4 | plain | 2 | 176.5 | 229.8 | 163.0 | 6.6 | 145.8 | 148.6 | 27.5 | 43.8 | 66.6 | 10.5 |
| blog | y4 | warmup | 1 | 147.6 | 176.2 | 106.8 | 5.1 | 89.0 | 92.0 | 12.0 | 29.9 | 42.9 | 7.0 |
| blog | y4 | warmup | 2 | 147.5 | 177.1 | 111.3 | 14.9 | 94.4 | 97.6 | 12.2 | 35.1 | 43.1 | 7.1 |
| codetriage | y4 | warmup | 1 | 175.2 | 244.1 | 147.5 | 5.2 | 120.0 | 125.2 | 20.2 | 36.3 | 57.5 | 10.9 |
| codetriage | y4 | warmup | 2 | 176.6 | 244.4 | 148.3 | 5.2 | 120.6 | 125.6 | 20.6 | 36.6 | 57.4 | 10.7 |
| hackatime | y4 | warmup | 1 | 201.0 | 280.6 | 185.9 | 5.1 | 159.2 | 164.9 | 29.5 | 45.4 | 78.1 | 11.8 |
| hackatime | y4 | warmup | 2 | 202.4 | 288.3 | 196.7 | 9.4 | 169.9 | 176.0 | 27.5 | 48.6 | 87.9 | 11.8 |
| pingcrm | y4 | warmup | 1 | 155.4 | 180.5 | 106.3 | 6.5 | 88.7 | 90.7 | 13.0 | 30.7 | 40.2 | 6.6 |
| pingcrm | y4 | warmup | 2 | 154.1 | 180.5 | 113.0 | 16.6 | 95.5 | 97.5 | 12.8 | 36.7 | 41.2 | 6.6 |
| react-starter-kit | y4 | warmup | 1 | 120.7 | 160.3 | 95.5 | 4.9 | 78.6 | 81.5 | 10.9 | 27.9 | 37.4 | 5.2 |
| react-starter-kit | y4 | warmup | 2 | 123.2 | 158.8 | 91.5 | 5.0 | 73.7 | 76.9 | 10.2 | 26.9 | 34.3 | 5.2 |
| redprints-cfp | y4 | warmup | 1 | 152.7 | 201.7 | 122.8 | 11.0 | 102.8 | 104.0 | 13.5 | 35.7 | 48.8 | 5.9 |
| redprints-cfp | y4 | warmup | 2 | 152.4 | 201.2 | 122.1 | 10.9 | 102.3 | 103.3 | 13.3 | 35.4 | 48.6 | 5.9 |
| writebook | y4 | warmup | 1 | 164.4 | 215.6 | 143.3 | 8.7 | 122.8 | 127.6 | 18.0 | 41.2 | 57.7 | 10.5 |
| writebook | y4 | warmup | 2 | 164.5 | 218.7 | 145.4 | 3.5 | 124.9 | 129.2 | 18.5 | 39.4 | 60.6 | 10.5 |
| blog | zm | plain | 1 | 143.1 | 161.3 | 107.9 | 6.2 | 94.5 | 95.9 | 18.8 | 35.2 | 34.8 | 7.0 |
| blog | zm | plain | 2 | 144.7 | 161.3 | 110.0 | 5.3 | 96.8 | 98.5 | 20.6 | 37.5 | 33.3 | 7.0 |
| hackatime | zm | plain | 1 | 188.4 | 237.2 | 170.2 | 5.5 | 154.1 | 155.4 | 35.5 | 56.2 | 51.9 | 11.7 |
| hackatime | zm | plain | 2 | 188.3 | 236.0 | 172.1 | 6.7 | 155.8 | 157.2 | 34.9 | 55.1 | 55.3 | 11.8 |
| pingcrm | zm | plain | 1 | 144.3 | 159.9 | 105.2 | 8.5 | 93.1 | 94.2 | 19.5 | 37.0 | 31.1 | 6.4 |
| pingcrm | zm | plain | 2 | 145.0 | 160.5 | 104.2 | 9.8 | 91.7 | 92.7 | 19.2 | 35.1 | 31.9 | 6.4 |
| react-starter-kit | zm | plain | 1 | 119.0 | 141.0 | 94.8 | 5.1 | 84.2 | 85.4 | 18.4 | 35.6 | 26.6 | 4.7 |
| react-starter-kit | zm | plain | 2 | 118.5 | 140.5 | 95.7 | 4.8 | 84.9 | 86.7 | 19.1 | 36.5 | 26.2 | 4.7 |
| redprints-cfp | zm | plain | 1 | 146.5 | 183.1 | 126.4 | 8.6 | 113.0 | 114.2 | 25.7 | 45.0 | 37.6 | 5.7 |
| redprints-cfp | zm | plain | 2 | 149.9 | 181.7 | 123.4 | 7.7 | 109.5 | 110.6 | 28.2 | 41.6 | 34.9 | 5.7 |
| writebook | zm | plain | 1 | 161.2 | 187.6 | 126.8 | 7.3 | 111.4 | 113.4 | 23.5 | 43.0 | 36.4 | 10.4 |
| writebook | zm | plain | 2 | 161.0 | 187.1 | 125.7 | 5.1 | 110.3 | 112.2 | 23.5 | 43.2 | 35.0 | 10.4 |
| blog | zm | warmup | 1 | 145.8 | 178.6 | 117.8 | 9.2 | 102.2 | 103.8 | 13.4 | 31.8 | 51.4 | 7.0 |
| blog | zm | warmup | 2 | 142.4 | 174.5 | 114.0 | 8.3 | 99.0 | 100.0 | 12.9 | 30.6 | 49.3 | 7.0 |
| hackatime | zm | warmup | 1 | 182.2 | 238.8 | 161.9 | 9.2 | 143.2 | 144.3 | 30.0 | 47.2 | 55.2 | 11.7 |
| hackatime | zm | warmup | 2 | 181.9 | 238.3 | 162.3 | 9.2 | 142.6 | 144.2 | 29.5 | 47.6 | 55.2 | 11.8 |
| pingcrm | zm | warmup | 1 | 143.5 | 172.9 | 110.8 | 9.6 | 97.0 | 97.8 | 12.2 | 32.0 | 47.0 | 6.4 |
| pingcrm | zm | warmup | 2 | 144.7 | 172.6 | 110.1 | 10.5 | 95.4 | 96.6 | 12.3 | 32.0 | 45.8 | 6.4 |
| react-starter-kit | zm | warmup | 1 | 118.6 | 155.6 | 99.6 | 8.9 | 86.0 | 87.7 | 10.3 | 28.9 | 43.7 | 4.7 |
| react-starter-kit | zm | warmup | 2 | 117.8 | 155.3 | 100.0 | 8.9 | 86.4 | 88.1 | 10.5 | 29.0 | 43.8 | 4.7 |
| redprints-cfp | zm | warmup | 1 | 145.3 | 194.4 | 122.4 | 13.5 | 105.1 | 106.2 | 11.9 | 34.6 | 53.9 | 5.7 |
| redprints-cfp | zm | warmup | 2 | 145.2 | 196.2 | 124.9 | 12.8 | 107.6 | 109.1 | 11.5 | 33.4 | 58.3 | 5.7 |
| writebook | zm | warmup | 1 | 158.0 | 205.0 | 137.7 | 6.7 | 121.2 | 122.8 | 21.0 | 38.6 | 52.7 | 10.4 |
| writebook | zm | warmup | 2 | 158.8 | 205.9 | 139.0 | 9.8 | 122.7 | 124.1 | 20.9 | 39.7 | 52.9 | 10.4 |

