# ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]

## Totals per request (mean of reps a and b; A/A = |a − b| / mean)

| Workload | Mode | App | Instructions | A/A | Objects | A/A | JIT-flat | GC runs |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- | ---: |
| GET /up | interpreter | floorapp | 1109187 | 0.20% | 242.1 | 0.00 | yes/yes | 0/0 |
| GET /up | interpreter | floorapp-fatal | 1110204 | 0.00% | 242.1 | 0.00 | yes/yes | 0/0 |
| GET /up | yjit | floorapp | 637734 | 3.25% | 244.2 | 0.00 | no/no | 0/0 |
| GET /up | yjit | floorapp-fatal | 632360 | 1.31% | 244.2 | 0.00 | no/no | 0/0 |
| GET /ok | interpreter | floorapp | 1178824 | 0.17% | 258.2 | 0.00 | yes/yes | 0/0 |
| GET /ok | interpreter | floorapp-fatal | 881696 | 0.02% | 185.2 | 0.00 | yes/yes | 0/0 |
| GET /ok | yjit | floorapp | 688540 | 0.15% | 262.0 | 0.00 | yes/yes | 0/0 |
| GET /ok | yjit | floorapp-fatal | 499892 | 0.22% | 188.0 | 0.00 | yes/yes | 0/0 |
| GET /items/42 | interpreter | floorapp | 1262860 | 0.00% | 270.1 | 0.02 | yes/yes | 0/0 |
| GET /items/42 | interpreter | floorapp-fatal | 926479 | 0.01% | 189.0 | 0.00 | yes/yes | 0/0 |
| GET /items/42 | yjit | floorapp | 719305 | 0.15% | 274.0 | 0.00 | yes/yes | 0/0 |
| GET /items/42 | yjit | floorapp-fatal | 511727 | 0.20% | 192.0 | 0.00 | yes/yes | 0/0 |

## Breakdown, floorapp: instructions per request by category (mean of reps), and objects per request

### GET /up

| Category | interpreter Ir | % | yjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 9388 | 0.8% | 7864 | 1.2% | 2.0 |
| log: broadcast | 21530 | 1.9% | 14295 | 2.2% | 5.0 |
| log: Logger level/add | 7537 | 0.7% | 4383 | 0.7% | 6.0 |
| log: SilenceRequest | 1227 | 0.1% | 495 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 13384 | 1.2% | 7931 | 1.2% | 0.0 |
| log: subscribers (messages) | 24865 | 2.2% | 14780 | 2.3% | 0.0 |
| structured events | 29707 | 2.7% | 18204 | 2.9% | 2.0 |
| instrumentation | 103485 | 9.3% | 44747 | 7.0% | 15.0 |
| executor & reloader | 116307 | 10.5% | 55949 | 8.8% | 9.0 |
| params | 70313 | 6.3% | 40230 | 6.3% | 6.0 |
| routing | 10512 | 0.9% | 6049 | 0.9% | 2.0 |
| controller callbacks | 21927 | 2.0% | 12010 | 1.9% | 0.0 |
| rendering & formats | 268854 | 24.2% | 153887 | 24.1% | 44.0 |
| response & headers | 187641 | 16.9% | 118349 | 18.6% | 35.0 |
| RemoteIp | 1845 | 0.2% | 675 | 0.1% | 2.0 |
| request object | 95421 | 8.6% | 52901 | 8.3% | 15.0 |
| static files | 44772 | 4.0% | 37218 | 5.8% | 23.0 |
| controller dispatch & action | 53237 | 4.8% | 33871 | 5.3% | 20.0 |
| other middleware | 22906 | 2.1% | 10443 | 1.6% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 29.0 |
| harness | 4320 | 0.4% | 3444 | 0.5% | 2.0 |
| **total** | **1109187** | 100% | **637734** | 100% | **242.1** |

### GET /ok

| Category | interpreter Ir | % | yjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: |
| log: IO write | 20400 | 1.7% | 10470 | 1.5% | 0.0 |
| log: formatting | 7444 | 0.6% | 5954 | 0.9% | 3.0 |
| log: TaggedLogging | 16198 | 1.4% | 12342 | 1.8% | 5.0 |
| log: broadcast | 23663 | 2.0% | 16100 | 2.3% | 3.0 |
| log: Logger level/add | 27978 | 2.4% | 20266 | 2.9% | 8.0 |
| log: SilenceRequest | 752 | 0.1% | 386 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 27813 | 2.4% | 21673 | 3.1% | 0.0 |
| log: subscribers (messages) | 85735 | 7.3% | 52076 | 7.6% | 8.0 |
| structured events | 104511 | 8.9% | 73095 | 10.6% | 28.0 |
| instrumentation | 111744 | 9.5% | 47008 | 6.8% | 19.0 |
| executor & reloader | 119312 | 10.1% | 57659 | 8.4% | 9.0 |
| params | 71542 | 6.1% | 40976 | 6.0% | 6.0 |
| routing | 8877 | 0.8% | 5042 | 0.7% | 2.0 |
| controller callbacks | 2670 | 0.2% | 1247 | 0.2% | 0.0 |
| rendering & formats | 144115 | 12.2% | 87438 | 12.7% | 26.0 |
| response & headers | 159123 | 13.5% | 93908 | 13.6% | 31.0 |
| RemoteIp | 37279 | 3.2% | 22302 | 3.2% | 17.0 |
| request object | 104109 | 8.8% | 52375 | 7.6% | 20.0 |
| static files | 44424 | 3.8% | 34490 | 5.0% | 23.0 |
| controller dispatch & action | 34206 | 2.9% | 19647 | 2.9% | 8.0 |
| other middleware | 22369 | 1.9% | 10599 | 1.5% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 15.0 |
| harness | 4552 | 0.4% | 3474 | 0.5% | 2.0 |
| **total** | **1178824** | 100% | **688540** | 100% | **258.2** |

### GET /items/42

| Category | interpreter Ir | % | yjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: |
| log: IO write | 27141 | 2.1% | 13812 | 1.9% | 0.0 |
| log: formatting | 9646 | 0.8% | 7842 | 1.1% | 4.0 |
| log: TaggedLogging | 18546 | 1.5% | 13900 | 1.9% | 6.0 |
| log: broadcast | 25156 | 2.0% | 17092 | 2.4% | 3.0 |
| log: Logger level/add | 32116 | 2.5% | 23356 | 3.2% | 8.0 |
| log: SilenceRequest | 649 | 0.1% | 283 | 0.0% | 0.0 |
| log: Rails::Rack::Logger | 27734 | 2.2% | 21747 | 3.0% | 0.0 |
| log: subscribers (messages) | 92199 | 7.3% | 58061 | 8.1% | 12.0 |
| structured events | 105671 | 8.4% | 74096 | 10.3% | 28.0 |
| instrumentation | 115210 | 9.1% | 48904 | 6.8% | 19.0 |
| executor & reloader | 121871 | 9.7% | 58963 | 8.2% | 9.0 |
| params | 97453 | 7.7% | 52188 | 7.3% | 8.0 |
| routing | 43573 | 3.5% | 22248 | 3.1% | 13.0 |
| controller callbacks | 2645 | 0.2% | 1129 | 0.2% | 0.0 |
| rendering & formats | 148646 | 11.8% | 90379 | 12.6% | 25.0 |
| response & headers | 159685 | 12.6% | 95803 | 13.3% | 31.0 |
| RemoteIp | 37143 | 2.9% | 22541 | 3.1% | 17.0 |
| request object | 120701 | 9.6% | 53137 | 7.4% | 23.0 |
| static files | 12008 | 1.0% | 8543 | 1.2% | 9.0 |
| controller dispatch & action | 35215 | 2.8% | 20180 | 2.8% | 9.0 |
| other middleware | 25449 | 2.0% | 11606 | 1.6% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 16.0 |
| harness | 4392 | 0.3% | 3485 | 0.5% | 2.0 |
| **total** | **1262860** | 100% | **719305** | 100% | **270.1** |

## Breakdown, floorapp-fatal: instructions per request by category (mean of reps), and objects per request

### GET /up

| Category | interpreter Ir | % | yjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 9651 | 0.9% | 7771 | 1.2% | 2.0 |
| log: broadcast | 21422 | 1.9% | 14388 | 2.3% | 5.0 |
| log: Logger level/add | 7274 | 0.7% | 4574 | 0.7% | 6.0 |
| log: SilenceRequest | 1237 | 0.1% | 474 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 12961 | 1.2% | 7885 | 1.2% | 0.0 |
| log: subscribers (messages) | 25051 | 2.3% | 14847 | 2.3% | 0.0 |
| structured events | 30058 | 2.7% | 18313 | 2.9% | 2.0 |
| instrumentation | 102842 | 9.3% | 44718 | 7.1% | 15.0 |
| executor & reloader | 116195 | 10.5% | 55837 | 8.8% | 9.0 |
| params | 70546 | 6.4% | 39983 | 6.3% | 6.0 |
| routing | 10672 | 1.0% | 5946 | 0.9% | 2.0 |
| controller callbacks | 22211 | 2.0% | 11665 | 1.8% | 0.0 |
| rendering & formats | 268822 | 24.2% | 158816 | 25.1% | 44.0 |
| response & headers | 188206 | 17.0% | 112004 | 17.7% | 35.0 |
| RemoteIp | 1871 | 0.2% | 675 | 0.1% | 2.0 |
| request object | 95366 | 8.6% | 51700 | 8.2% | 15.0 |
| static files | 44695 | 4.0% | 34702 | 5.5% | 23.0 |
| controller dispatch & action | 53578 | 4.8% | 32681 | 5.2% | 20.0 |
| other middleware | 22999 | 2.1% | 11959 | 1.9% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 29.0 |
| harness | 4537 | 0.4% | 3414 | 0.5% | 2.0 |
| **total** | **1110204** | 100% | **632360** | 100% | **242.1** |

### GET /ok

| Category | interpreter Ir | % | yjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 9391 | 1.1% | 7453 | 1.5% | 2.0 |
| log: broadcast | 16123 | 1.8% | 11023 | 2.2% | 3.0 |
| log: Logger level/add | 9417 | 1.1% | 7510 | 1.5% | 6.0 |
| log: SilenceRequest | 778 | 0.1% | 490 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 13123 | 1.5% | 7892 | 1.6% | 0.0 |
| log: subscribers (messages) | 25066 | 2.8% | 14917 | 3.0% | 0.0 |
| structured events | 27128 | 3.1% | 16413 | 3.3% | 2.0 |
| instrumentation | 97339 | 11.0% | 43788 | 8.8% | 15.0 |
| executor & reloader | 110741 | 12.6% | 52851 | 10.6% | 9.0 |
| params | 70278 | 8.0% | 40884 | 8.2% | 6.0 |
| routing | 8706 | 1.0% | 5080 | 1.0% | 2.0 |
| controller callbacks | 2871 | 0.3% | 1041 | 0.2% | 0.0 |
| rendering & formats | 144772 | 16.4% | 87045 | 17.4% | 26.0 |
| response & headers | 156220 | 17.7% | 93802 | 18.8% | 31.0 |
| RemoteIp | 2077 | 0.2% | 753 | 0.2% | 2.0 |
| request object | 90556 | 10.3% | 47688 | 9.5% | 15.0 |
| static files | 45092 | 5.1% | 34323 | 6.9% | 23.0 |
| controller dispatch & action | 24438 | 2.8% | 13040 | 2.6% | 8.0 |
| other middleware | 23020 | 2.6% | 10486 | 2.1% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 15.0 |
| harness | 4551 | 0.5% | 3404 | 0.7% | 2.0 |
| **total** | **881696** | 100% | **499892** | 100% | **185.2** |

### GET /items/42

| Category | interpreter Ir | % | yjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 9618 | 1.0% | 7514 | 1.5% | 2.0 |
| log: broadcast | 16216 | 1.8% | 11542 | 2.3% | 3.0 |
| log: Logger level/add | 9468 | 1.0% | 7132 | 1.4% | 6.0 |
| log: SilenceRequest | 711 | 0.1% | 314 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 12968 | 1.4% | 7777 | 1.5% | 0.0 |
| log: subscribers (messages) | 25056 | 2.7% | 14724 | 2.9% | 0.0 |
| structured events | 26844 | 2.9% | 16968 | 3.3% | 2.0 |
| instrumentation | 100538 | 10.9% | 45545 | 8.9% | 15.0 |
| executor & reloader | 110130 | 11.9% | 53081 | 10.4% | 9.0 |
| params | 95672 | 10.3% | 52224 | 10.2% | 8.0 |
| routing | 43199 | 4.7% | 21790 | 4.3% | 13.0 |
| controller callbacks | 2726 | 0.3% | 1144 | 0.2% | 0.0 |
| rendering & formats | 149176 | 16.1% | 88843 | 17.4% | 25.0 |
| response & headers | 160248 | 17.3% | 96888 | 18.9% | 31.0 |
| RemoteIp | 1979 | 0.2% | 722 | 0.1% | 2.0 |
| request object | 94512 | 10.2% | 49331 | 9.6% | 17.0 |
| static files | 12015 | 1.3% | 8329 | 1.6% | 9.0 |
| controller dispatch & action | 25251 | 2.7% | 13141 | 2.6% | 9.0 |
| other middleware | 25746 | 2.8% | 11408 | 2.2% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 16.0 |
| harness | 4396 | 0.5% | 3300 | 0.6% | 2.0 |
| **total** | **926479** | 100% | **511727** | 100% | **189.0** |

## Logging as generated against :fatal (same Ruby, same mode)

| Workload | Mode | Generated Ir | :fatal Ir | Δ | Δ % of generated | A/A gen | A/A fatal | Δ objects | A/A objects |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| GET /up | interpreter | 1109187 | 1110204 | -1017 | -0.1% | 0.20% | 0.00% | 0.0 | 0.00/0.00 |
| GET /up | yjit | 637734 | 632360 | 5373 | 0.8% | 3.25% | 1.31% | 0.0 | 0.00/0.00 |
| GET /ok | interpreter | 1178824 | 881696 | 297128 | 25.2% | 0.17% | 0.02% | 73.0 | 0.00/0.00 |
| GET /ok | yjit | 688540 | 499892 | 188648 | 27.4% | 0.15% | 0.22% | 74.0 | 0.00/0.00 |
| GET /items/42 | interpreter | 1262860 | 926479 | 336380 | 26.6% | 0.00% | 0.01% | 81.0 | 0.02/0.00 |
| GET /items/42 | yjit | 719305 | 511727 | 207577 | 28.9% | 0.15% | 0.20% | 82.0 | 0.00/0.00 |
