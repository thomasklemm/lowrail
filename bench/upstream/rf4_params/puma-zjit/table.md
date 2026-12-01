# Puma request cohort: puma-zjit

Ruby `/home/user/rubies/master-0d399335b7/bin/ruby --zjit`, 20 rounds, 30 windows of 400 requests, paths /items/42 /items/42?page=2&per_page=20; identical bodies across processes: true.

| Metric | Variant | Base (median of p10) | Change [95%] | A/A [95%] | JIT-flat | GC-free |
| --- | --- | ---: | --- | --- | --- | --- |
| wall | rails-pfmemo | 415.5 µs | -0.20% [-2.08, +0.77] | +0.67% [-0.76, +1.09] | true | true |
| wall | rails-nopost | 415.5 µs | +0.96% [-1.30, +1.86] | +0.67% [-0.76, +1.09] | true | true |
| cpu | rails-pfmemo | 412.3 µs | -0.85% [-2.01, +0.38] | -0.04% [-1.24, +0.86] | true | true |
| cpu | rails-nopost | 412.3 µs | +0.35% [-0.80, +1.76] | -0.04% [-1.13, +0.86] | true | true |
