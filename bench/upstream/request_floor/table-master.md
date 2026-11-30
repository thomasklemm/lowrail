# ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux]

## Totals per request (mean of reps a and b; A/A = |a − b| / mean)

| Workload | Mode | App | Instructions | A/A | Objects | A/A | JIT-flat | GC runs |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- | ---: |
| GET /up | interpreter | floorapp | 1106449 | 0.18% | 239.1 | 0.00 | yes/yes | 0/0 |
| GET /up | interpreter | floorapp-fatal | 1103456 | 0.08% | 239.1 | 0.00 | yes/yes | 0/0 |
| GET /up | yjit | floorapp | 634581 | 6.08% | 241.2 | 0.00 | no/no | 0/0 |
| GET /up | yjit | floorapp-fatal | 623054 | 2.59% | 241.1 | 0.15 | yes/no | 0/0 |
| GET /up | zjit | floorapp | 624978 | 0.15% | 239.1 | 0.00 | yes/yes | 0/0 |
| GET /up | zjit | floorapp-fatal | 625110 | 0.28% | 239.1 | 0.00 | yes/yes | 0/0 |
| GET /ok | interpreter | floorapp | 1183357 | 0.02% | 256.2 | 0.06 | yes/yes | 0/0 |
| GET /ok | interpreter | floorapp-fatal | 885788 | 0.02% | 183.2 | 0.00 | yes/yes | 0/0 |
| GET /ok | yjit | floorapp | 688400 | 0.01% | 260.0 | 0.00 | yes/yes | 0/0 |
| GET /ok | yjit | floorapp-fatal | 499941 | 0.15% | 186.0 | 0.00 | yes/yes | 0/0 |
| GET /ok | zjit | floorapp | 716471 | 0.14% | 256.0 | 0.02 | yes/yes | 0/0 |
| GET /ok | zjit | floorapp-fatal | 522198 | 0.30% | 183.0 | 0.00 | yes/yes | 0/0 |
| GET /items/42 | interpreter | floorapp | 1261958 | 0.03% | 267.2 | 0.06 | yes/yes | 0/0 |
| GET /items/42 | interpreter | floorapp-fatal | 934036 | 0.48% | 186.0 | 0.00 | yes/yes | 0/0 |
| GET /items/42 | yjit | floorapp | 722021 | 0.05% | 271.0 | 0.00 | yes/yes | 0/0 |
| GET /items/42 | yjit | floorapp-fatal | 518188 | 0.97% | 189.1 | 0.12 | yes/no | 0/0 |
| GET /items/42 | zjit | floorapp | 774418 | 0.07% | 267.1 | 0.07 | yes/yes | 0/0 |
| GET /items/42 | zjit | floorapp-fatal | 563000 | 1.58% | 186.1 | 0.11 | no/yes | 0/0 |

## Breakdown, floorapp: instructions per request by category (mean of reps), and objects per request

### GET /up

| Category | interpreter Ir | % | yjit Ir | % | zjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 9831 | 0.9% | 7762 | 1.2% | 7989 | 1.3% | 2.0 |
| log: broadcast | 21579 | 2.0% | 14205 | 2.2% | 14518 | 2.3% | 5.0 |
| log: Logger level/add | 7548 | 0.7% | 4803 | 0.8% | 5088 | 0.8% | 6.0 |
| log: SilenceRequest | 1216 | 0.1% | 448 | 0.1% | 505 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 13056 | 1.2% | 7499 | 1.2% | 8402 | 1.3% | 0.0 |
| log: subscribers (messages) | 25263 | 2.3% | 14489 | 2.3% | 14559 | 2.3% | 0.0 |
| structured events | 29967 | 2.7% | 18891 | 3.0% | 18704 | 3.0% | 2.0 |
| instrumentation | 106516 | 9.6% | 43895 | 6.9% | 48876 | 7.8% | 15.0 |
| executor & reloader | 117718 | 10.6% | 55709 | 8.8% | 56056 | 9.0% | 9.0 |
| params | 72446 | 6.5% | 43982 | 6.9% | 42513 | 6.8% | 6.0 |
| routing | 10882 | 1.0% | 6010 | 0.9% | 6699 | 1.1% | 2.0 |
| controller callbacks | 22542 | 2.0% | 12231 | 1.9% | 12077 | 1.9% | 0.0 |
| rendering & formats | 257803 | 23.3% | 160604 | 25.3% | 145825 | 23.3% | 42.0 |
| response & headers | 184723 | 16.7% | 106660 | 16.8% | 107420 | 17.2% | 35.0 |
| RemoteIp | 1741 | 0.2% | 546 | 0.1% | 201 | 0.0% | 2.0 |
| request object | 97905 | 8.8% | 50265 | 7.9% | 53563 | 8.6% | 15.0 |
| static files | 45003 | 4.1% | 35472 | 5.6% | 35777 | 5.7% | 23.0 |
| controller dispatch & action | 53021 | 4.8% | 35659 | 5.6% | 32985 | 5.3% | 19.0 |
| other middleware | 23161 | 2.1% | 11891 | 1.9% | 9414 | 1.5% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 0 | 0.0% | 29.0 |
| harness | 4518 | 0.4% | 3551 | 0.6% | 3798 | 0.6% | 2.0 |
| **total** | **1106449** | 100% | **634581** | 100% | **624978** | 100% | **239.1** |

### GET /ok

| Category | interpreter Ir | % | yjit Ir | % | zjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| log: IO write | 20935 | 1.8% | 10471 | 1.5% | 11786 | 1.6% | 0.0 |
| log: formatting | 7435 | 0.6% | 6328 | 0.9% | 5375 | 0.8% | 3.0 |
| log: TaggedLogging | 16385 | 1.4% | 12475 | 1.8% | 12292 | 1.7% | 5.0 |
| log: broadcast | 23759 | 2.0% | 15918 | 2.3% | 16578 | 2.3% | 3.0 |
| log: Logger level/add | 29447 | 2.5% | 21679 | 3.1% | 25178 | 3.5% | 8.0 |
| log: SilenceRequest | 793 | 0.1% | 355 | 0.1% | 453 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 28237 | 2.4% | 21854 | 3.2% | 22573 | 3.2% | 0.0 |
| log: subscribers (messages) | 83587 | 7.1% | 50279 | 7.3% | 48674 | 6.8% | 8.0 |
| structured events | 107491 | 9.1% | 76561 | 11.1% | 76787 | 10.7% | 28.0 |
| instrumentation | 115900 | 9.8% | 47260 | 6.9% | 57928 | 8.1% | 19.0 |
| executor & reloader | 120120 | 10.2% | 56844 | 8.3% | 57428 | 8.0% | 9.0 |
| params | 73689 | 6.2% | 44549 | 6.5% | 42989 | 6.0% | 6.0 |
| routing | 8940 | 0.8% | 5127 | 0.7% | 5405 | 0.8% | 2.0 |
| controller callbacks | 2648 | 0.2% | 1138 | 0.2% | 1346 | 0.2% | 0.0 |
| rendering & formats | 142339 | 12.0% | 85125 | 12.4% | 92092 | 12.9% | 24.0 |
| response & headers | 153180 | 12.9% | 88799 | 12.9% | 89430 | 12.5% | 31.0 |
| RemoteIp | 36929 | 3.1% | 21622 | 3.1% | 22681 | 3.2% | 17.0 |
| request object | 102750 | 8.7% | 51238 | 7.4% | 56386 | 7.9% | 20.0 |
| static files | 45148 | 3.8% | 35536 | 5.2% | 35768 | 5.0% | 23.0 |
| controller dispatch & action | 35852 | 3.0% | 20040 | 2.9% | 22041 | 3.1% | 8.0 |
| other middleware | 23419 | 2.0% | 11708 | 1.7% | 9610 | 1.3% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 0 | 0.0% | 15.0 |
| harness | 4364 | 0.4% | 3483 | 0.5% | 3662 | 0.5% | 2.0 |
| **total** | **1183357** | 100% | **688400** | 100% | **716471** | 100% | **256.2** |

### GET /items/42

| Category | interpreter Ir | % | yjit Ir | % | zjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| log: IO write | 27806 | 2.2% | 13811 | 1.9% | 15746 | 2.0% | 0.0 |
| log: formatting | 9924 | 0.8% | 8575 | 1.2% | 7011 | 0.9% | 4.0 |
| log: TaggedLogging | 18772 | 1.5% | 14130 | 2.0% | 13821 | 1.8% | 6.0 |
| log: broadcast | 25791 | 2.0% | 16949 | 2.3% | 17520 | 2.3% | 3.0 |
| log: Logger level/add | 33603 | 2.7% | 24422 | 3.4% | 28473 | 3.7% | 8.0 |
| log: SilenceRequest | 695 | 0.1% | 329 | 0.0% | 371 | 0.0% | 0.0 |
| log: Rails::Rack::Logger | 27898 | 2.2% | 22164 | 3.1% | 23500 | 3.0% | 0.0 |
| log: subscribers (messages) | 90488 | 7.2% | 56435 | 7.8% | 54430 | 7.0% | 12.0 |
| structured events | 108740 | 8.6% | 77291 | 10.7% | 78652 | 10.2% | 28.0 |
| instrumentation | 119907 | 9.5% | 48792 | 6.8% | 62292 | 8.0% | 19.0 |
| executor & reloader | 121875 | 9.7% | 57898 | 8.0% | 59707 | 7.7% | 9.0 |
| params | 105123 | 8.3% | 61140 | 8.5% | 58794 | 7.6% | 8.0 |
| routing | 44162 | 3.5% | 23504 | 3.3% | 29959 | 3.9% | 13.0 |
| controller callbacks | 2792 | 0.2% | 1329 | 0.2% | 2161 | 0.3% | 0.0 |
| rendering & formats | 144740 | 11.5% | 85717 | 11.9% | 95451 | 12.3% | 23.0 |
| response & headers | 156293 | 12.4% | 91004 | 12.6% | 95146 | 12.3% | 31.0 |
| RemoteIp | 36597 | 2.9% | 21319 | 3.0% | 23747 | 3.1% | 17.0 |
| request object | 109204 | 8.7% | 52796 | 7.3% | 57257 | 7.4% | 22.0 |
| static files | 11233 | 0.9% | 7627 | 1.1% | 7398 | 1.0% | 9.0 |
| controller dispatch & action | 36576 | 2.9% | 20211 | 2.8% | 26828 | 3.5% | 9.0 |
| other middleware | 25219 | 2.0% | 12832 | 1.8% | 11706 | 1.5% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 0 | 0.0% | 16.0 |
| harness | 4508 | 0.4% | 3736 | 0.5% | 4436 | 0.6% | 2.0 |
| **total** | **1261958** | 100% | **722021** | 100% | **774418** | 100% | **267.2** |

## Breakdown, floorapp-fatal: instructions per request by category (mean of reps), and objects per request

### GET /up

| Category | interpreter Ir | % | yjit Ir | % | zjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 9805 | 0.9% | 7746 | 1.2% | 7669 | 1.2% | 2.0 |
| log: broadcast | 21683 | 2.0% | 14369 | 2.3% | 14817 | 2.4% | 5.0 |
| log: Logger level/add | 7435 | 0.7% | 4669 | 0.7% | 4954 | 0.8% | 6.0 |
| log: SilenceRequest | 1375 | 0.1% | 438 | 0.1% | 541 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 13036 | 1.2% | 7679 | 1.2% | 8267 | 1.3% | 0.0 |
| log: subscribers (messages) | 24867 | 2.3% | 14467 | 2.3% | 14270 | 2.3% | 0.0 |
| structured events | 29989 | 2.7% | 18802 | 3.0% | 19214 | 3.1% | 2.0 |
| instrumentation | 107009 | 9.7% | 44320 | 7.1% | 49081 | 7.9% | 15.0 |
| executor & reloader | 117222 | 10.6% | 55330 | 8.9% | 55971 | 9.0% | 9.0 |
| params | 72722 | 6.6% | 44130 | 7.1% | 42475 | 6.8% | 6.0 |
| routing | 10826 | 1.0% | 6035 | 1.0% | 6564 | 1.1% | 2.0 |
| controller callbacks | 22249 | 2.0% | 12096 | 1.9% | 12128 | 1.9% | 0.0 |
| rendering & formats | 257910 | 23.4% | 144564 | 23.2% | 145742 | 23.3% | 42.0 |
| response & headers | 185214 | 16.8% | 108702 | 17.4% | 107814 | 17.2% | 35.0 |
| RemoteIp | 1788 | 0.2% | 525 | 0.1% | 185 | 0.0% | 2.0 |
| request object | 94214 | 8.5% | 53392 | 8.6% | 53112 | 8.5% | 15.0 |
| static files | 45221 | 4.1% | 38228 | 6.1% | 35900 | 5.7% | 23.0 |
| controller dispatch & action | 53527 | 4.9% | 32110 | 5.2% | 32979 | 5.3% | 19.0 |
| other middleware | 22955 | 2.1% | 11787 | 1.9% | 9630 | 1.5% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 0 | 0.0% | 29.0 |
| harness | 4400 | 0.4% | 3654 | 0.6% | 3788 | 0.6% | 2.0 |
| **total** | **1103456** | 100% | **623054** | 100% | **625110** | 100% | **239.1** |

### GET /ok

| Category | interpreter Ir | % | yjit Ir | % | zjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 10020 | 1.1% | 7640 | 1.5% | 7960 | 1.5% | 2.0 |
| log: broadcast | 15996 | 1.8% | 11507 | 2.3% | 11974 | 2.3% | 3.0 |
| log: Logger level/add | 10035 | 1.1% | 7568 | 1.5% | 8430 | 1.6% | 6.0 |
| log: SilenceRequest | 767 | 0.1% | 402 | 0.1% | 340 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 13034 | 1.5% | 7676 | 1.5% | 8290 | 1.6% | 0.0 |
| log: subscribers (messages) | 25011 | 2.8% | 14147 | 2.8% | 14760 | 2.8% | 0.0 |
| structured events | 27340 | 3.1% | 17771 | 3.6% | 17629 | 3.4% | 2.0 |
| instrumentation | 100810 | 11.4% | 43554 | 8.7% | 53347 | 10.2% | 15.0 |
| executor & reloader | 111989 | 12.6% | 52406 | 10.5% | 54126 | 10.4% | 9.0 |
| params | 73150 | 8.3% | 44250 | 8.9% | 43064 | 8.2% | 6.0 |
| routing | 9067 | 1.0% | 5129 | 1.0% | 5510 | 1.1% | 2.0 |
| controller callbacks | 2818 | 0.3% | 1227 | 0.2% | 1444 | 0.3% | 0.0 |
| rendering & formats | 141823 | 16.0% | 85109 | 17.0% | 91675 | 17.6% | 24.0 |
| response & headers | 153466 | 17.3% | 87753 | 17.6% | 89297 | 17.1% | 31.0 |
| RemoteIp | 1844 | 0.2% | 520 | 0.1% | 221 | 0.0% | 2.0 |
| request object | 91155 | 10.3% | 48844 | 9.8% | 50793 | 9.7% | 15.0 |
| static files | 45253 | 5.1% | 35511 | 7.1% | 35717 | 6.8% | 23.0 |
| controller dispatch & action | 25068 | 2.8% | 13471 | 2.7% | 14249 | 2.7% | 8.0 |
| other middleware | 22760 | 2.6% | 11904 | 2.4% | 9544 | 1.8% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 0 | 0.0% | 15.0 |
| harness | 4373 | 0.5% | 3541 | 0.7% | 3817 | 0.7% | 2.0 |
| **total** | **885788** | 100% | **499941** | 100% | **522198** | 100% | **183.2** |

### GET /items/42

| Category | interpreter Ir | % | yjit Ir | % | zjit Ir | % | objects (interp) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| log: TaggedLogging | 9987 | 1.1% | 7875 | 1.5% | 7780 | 1.4% | 2.0 |
| log: broadcast | 15978 | 1.7% | 11431 | 2.2% | 11593 | 2.1% | 3.0 |
| log: Logger level/add | 9668 | 1.0% | 7468 | 1.4% | 8477 | 1.5% | 6.0 |
| log: SilenceRequest | 695 | 0.1% | 304 | 0.1% | 319 | 0.1% | 0.0 |
| log: Rails::Rack::Logger | 12980 | 1.4% | 7823 | 1.5% | 9008 | 1.6% | 0.0 |
| log: subscribers (messages) | 25043 | 2.7% | 14266 | 2.8% | 14271 | 2.5% | 0.0 |
| structured events | 27949 | 3.0% | 17672 | 3.4% | 18084 | 3.2% | 2.0 |
| instrumentation | 103353 | 11.1% | 45452 | 8.8% | 57998 | 10.3% | 15.0 |
| executor & reloader | 111909 | 12.0% | 52683 | 10.2% | 55160 | 9.8% | 9.0 |
| params | 102467 | 11.0% | 60723 | 11.7% | 58050 | 10.3% | 8.0 |
| routing | 44488 | 4.8% | 24027 | 4.6% | 30255 | 5.4% | 13.0 |
| controller callbacks | 2869 | 0.3% | 1139 | 0.2% | 1981 | 0.4% | 0.0 |
| rendering & formats | 142603 | 15.3% | 85869 | 16.6% | 95049 | 16.9% | 23.0 |
| response & headers | 155903 | 16.7% | 91147 | 17.6% | 99523 | 17.7% | 31.0 |
| RemoteIp | 1771 | 0.2% | 561 | 0.1% | 753 | 0.1% | 2.0 |
| request object | 99279 | 10.6% | 49673 | 9.6% | 52013 | 9.2% | 16.0 |
| static files | 11146 | 1.2% | 7669 | 1.5% | 7522 | 1.3% | 9.0 |
| controller dispatch & action | 26074 | 2.8% | 13740 | 2.7% | 18894 | 3.4% | 9.0 |
| other middleware | 25461 | 2.7% | 15096 | 2.9% | 11825 | 2.1% | 3.0 |
| other (Ruby core, gems) | 0 | 0.0% | 0 | 0.0% | 0 | 0.0% | 16.0 |
| harness | 4404 | 0.5% | 3561 | 0.7% | 4437 | 0.8% | 2.0 |
| **total** | **934036** | 100% | **518188** | 100% | **563000** | 100% | **186.0** |

## Logging as generated against :fatal (same Ruby, same mode)

| Workload | Mode | Generated Ir | :fatal Ir | Δ | Δ % of generated | A/A gen | A/A fatal | Δ objects | A/A objects |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| GET /up | interpreter | 1106449 | 1103456 | 2992 | 0.3% | 0.18% | 0.08% | 0.0 | 0.00/0.00 |
| GET /up | yjit | 634581 | 623054 | 11527 | 1.8% | 6.08% | 2.59% | 0.1 | 0.00/0.15 |
| GET /up | zjit | 624978 | 625110 | -132 | -0.0% | 0.15% | 0.28% | 0.0 | 0.00/0.00 |
| GET /ok | interpreter | 1183357 | 885788 | 297568 | 25.1% | 0.02% | 0.02% | 73.0 | 0.06/0.00 |
| GET /ok | yjit | 688400 | 499941 | 188459 | 27.4% | 0.01% | 0.15% | 74.0 | 0.00/0.00 |
| GET /ok | zjit | 716471 | 522198 | 194273 | 27.1% | 0.14% | 0.30% | 73.0 | 0.02/0.00 |
| GET /items/42 | interpreter | 1261958 | 934036 | 327922 | 26.0% | 0.03% | 0.48% | 81.2 | 0.06/0.00 |
| GET /items/42 | yjit | 722021 | 518188 | 203833 | 28.2% | 0.05% | 0.97% | 81.9 | 0.00/0.12 |
| GET /items/42 | zjit | 774418 | 563000 | 211417 | 27.3% | 0.07% | 1.58% | 81.0 | 0.07/0.11 |
