<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 117s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.000 [0.993, 1.006] |
| `Dash: read and write properties` | same | cpu 0.995 [0.982, 1.008] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.999 [0.993, 1.006] |
| `Dash.new: coerced properties` | same | cpu 0.999 [0.992, 1.005] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.002 [0.995, 1.009] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.002 [0.996, 1.007] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.000 [0.992, 1.009] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.005 [0.993, 1.017] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.005 [0.996, 1.011] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.996 [0.988, 1.001] |
| `Mash.new: a flat Hash` | same | cpu 1.001 [0.994, 1.009] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.995, 1.005] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.998 [0.993, 1.004] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.998 [0.993, 1.002] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.999 [0.995, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.997 [0.990, 1.005] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.995 [0.980, 1.006] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.004 [0.998, 1.011] |
| `Mash.new: a nested JSON response` | same | cpu 1.000 [0.994, 1.007] |
| `Mash: read keys as methods` | same | cpu 1.000 [0.992, 1.010] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.995, 1.007] |
| `Mash: read keys with [] and dig` | same | cpu 1.000 [0.993, 1.005] |
| `Mash: write new keys as methods` | same | cpu 1.003 [0.996, 1.009] |
| `Mash: overwrite a key as a method` | same | cpu 1.000 [0.994, 1.006] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.999 [0.993, 1.005] |
| `Mash#deep_merge: a nested update` | same | cpu 1.001 [0.995, 1.009] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.998 [0.988, 1.007] |

Across the board:

- cpu 1.000 [0.997, 1.004] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 110s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.001 [0.995, 1.008] |
| `Dash: read and write properties` | same | cpu 1.012 [1.005, 1.025] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.005 [0.997, 1.013] |
| `Dash.new: coerced properties` | same | cpu 1.000 [0.995, 1.005] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.995 [0.991, 0.999] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.994 [0.990, 1.000] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.004 [0.999, 1.009] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.992 [0.981, 1.008] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.012 [0.999, 1.022] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.996, 1.004] |
| `Mash.new: a flat Hash` | same | cpu 0.994 [0.992, 0.998] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.997 [0.994, 0.999] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.999 [0.997, 1.002] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.000 [0.998, 1.002] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.001 [0.998, 1.005] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.003 [0.997, 1.008] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.992 [0.988, 0.998] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.001 [0.997, 1.005] |
| `Mash.new: a nested JSON response` | same | cpu 1.004 [1.001, 1.008] |
| `Mash: read keys as methods` | same | cpu 1.004 [0.999, 1.010] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.998, 1.004] |
| `Mash: read keys with [] and dig` | same | cpu 1.002 [0.997, 1.006] |
| `Mash: write new keys as methods` | same | cpu 1.005 [1.001, 1.009] |
| `Mash: overwrite a key as a method` | same | cpu 1.003 [0.999, 1.007] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.997 [0.993, 1.002] |
| `Mash#deep_merge: a nested update` | same | cpu 1.003 [0.999, 1.006] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.997 [0.992, 1.002] |

Across the board:

- cpu 1.001 [0.999, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.984 [0.981, 0.986] |
| `Dash: read and write properties` | same | cpu 1.006 [0.996, 1.016] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.991 [0.980, 1.002] |
| `Dash.new: coerced properties` | same | cpu 1.002 [0.996, 1.007] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.994 [0.984, 1.001] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.001 [0.997, 1.006] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.019 [1.012, 1.025] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.997 [0.988, 1.007] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.995 [0.989, 1.001] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.001 [0.999, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 0.997 [0.993, 1.000] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.998 [0.995, 1.002] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.004 [1.001, 1.007] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.001 [0.998, 1.004] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.996, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.996 [0.990, 1.002] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.996 [0.990, 1.002] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.001 [0.993, 1.007] |
| `Mash.new: a nested JSON response` | same | cpu 1.000 [0.995, 1.005] |
| `Mash: read keys as methods` | same | cpu 1.008 [0.999, 1.015] |
| `Mash: read keys with suffixes` | same | cpu 0.999 [0.996, 1.002] |
| `Mash: read keys with [] and dig` | same | cpu 1.005 [1.001, 1.008] |
| `Mash: write new keys as methods` | same | cpu 1.001 [0.996, 1.006] |
| `Mash: overwrite a key as a method` | same | cpu 0.997 [0.993, 1.003] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.984 [0.982, 0.987] |
| `Mash#deep_merge: a nested update` | same | cpu 1.003 [0.998, 1.009] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.000 [0.992, 1.011] |

Across the board:

- cpu 1.000 [0.998, 1.002] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

