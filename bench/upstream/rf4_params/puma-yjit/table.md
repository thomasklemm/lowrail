# Puma request cohort: puma-yjit

Ruby `/home/user/.local/share/mise/installs/ruby/4.0.10/bin/ruby --yjit`, 20 rounds, 30 windows of 400 requests, paths /items/42 /items/42?page=2&per_page=20; identical bodies across processes: true.

| Metric | Variant | Base (median of p10) | Change [95%] | A/A [95%] | JIT-flat | GC-free |
| --- | --- | ---: | --- | --- | --- | --- |
| wall | rails-pfmemo | 385.3 µs | -1.32% [-3.73, +1.13] | +0.91% [-1.12, +2.57] | false | true |
| wall | rails-nopost | 385.3 µs | -0.09% [-2.34, +2.35] | +0.91% [-1.12, +2.57] | false | true |
| cpu | rails-pfmemo | 380.2 µs | -1.35% [-4.39, +0.78] | +1.67% [-1.04, +2.02] | false | true |
| cpu | rails-nopost | 380.2 µs | -0.51% [-2.70, +1.65] | +1.67% [-1.07, +2.02] | false | true |
