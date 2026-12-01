# Puma request cohort: puma-interp

Ruby `/home/user/.local/share/mise/installs/ruby/4.0.10/bin/ruby `, 20 rounds, 30 windows of 400 requests, paths /items/42 /items/42?page=2&per_page=20; identical bodies across processes: true.

| Metric | Variant | Base (median of p10) | Change [95%] | A/A [95%] | JIT-flat | GC-free |
| --- | --- | ---: | --- | --- | --- | --- |
| wall | rails-pfmemo | 699.1 µs | -1.25% [-2.80, -0.09] | +0.17% [-1.70, +1.49] | true | true |
| wall | rails-nopost | 699.1 µs | -0.89% [-2.41, -0.14] | +0.17% [-1.70, +1.50] | true | true |
| cpu | rails-pfmemo | 697.1 µs | -1.12% [-2.58, -0.16] | +0.09% [-1.62, +1.59] | true | true |
| cpu | rails-nopost | 697.1 µs | -1.15% [-2.23, +0.12] | +0.09% [-1.74, +1.59] | true | true |
