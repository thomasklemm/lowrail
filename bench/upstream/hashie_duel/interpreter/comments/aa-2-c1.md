<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 119s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.002 [0.994, 1.012] |
| `Dash: read and write properties` | same | cpu 1.006 [0.994, 1.019] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.999 [0.990, 1.008] |
| `Dash.new: coerced properties` | same | cpu 1.003 [0.994, 1.011] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.996 [0.981, 1.012] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.996 [0.989, 1.003] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.003 [0.992, 1.015] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.004 [0.992, 1.017] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.006 [0.997, 1.015] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.998, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 1.009 [1.000, 1.020] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.005 [1.000, 1.010] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.004 [0.997, 1.012] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.002 [0.998, 1.007] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.999 [0.995, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.001 [0.994, 1.011] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.003 [0.994, 1.013] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.001 [0.996, 1.006] |
| `Mash.new: a nested JSON response` | same | cpu 1.008 [0.996, 1.018] |
| `Mash: read keys as methods` | same | cpu 1.003 [0.993, 1.015] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.994, 1.008] |
| `Mash: read keys with [] and dig` | same | cpu 1.002 [0.998, 1.006] |
| `Mash: write new keys as methods` | same | cpu 1.004 [0.995, 1.014] |
| `Mash: overwrite a key as a method` | same | cpu 1.000 [0.993, 1.008] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.999 [0.992, 1.006] |
| `Mash#deep_merge: a nested update` | same | cpu 1.004 [0.996, 1.013] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.007 [0.996, 1.020] |

Across the board:

- cpu 1.002 [0.998, 1.006] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 113s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.992 [0.986, 0.997] |
| `Dash: read and write properties` | same | cpu 0.992 [0.977, 0.998] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.998 [0.986, 1.005] |
| `Dash.new: coerced properties` | same | cpu 1.000 [0.997, 1.003] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.998 [0.994, 1.001] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.995 [0.991, 0.999] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.995 [0.986, 1.002] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.980 [0.965, 0.989] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.003 [0.994, 1.010] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.997 [0.993, 1.001] |
| `Mash.new: a flat Hash` | same | cpu 0.996 [0.994, 0.999] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.998 [0.987, 1.008] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.010 [1.001, 1.019] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.008 [0.999, 1.018] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.996, 1.004] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.002 [0.998, 1.005] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.001 [0.996, 1.005] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.992 [0.989, 0.996] |
| `Mash.new: a nested JSON response` | same | cpu 1.000 [0.996, 1.005] |
| `Mash: read keys as methods` | same | cpu 1.002 [0.996, 1.006] |
| `Mash: read keys with suffixes` | same | cpu 1.002 [0.999, 1.005] |
| `Mash: read keys with [] and dig` | same | cpu 1.004 [0.998, 1.008] |
| `Mash: write new keys as methods` | same | cpu 1.002 [0.999, 1.004] |
| `Mash: overwrite a key as a method` | same | cpu 0.995 [0.992, 0.998] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.005 [0.999, 1.010] |
| `Mash#deep_merge: a nested update` | same | cpu 0.997 [0.995, 1.000] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.992 [0.987, 0.997] |

Across the board:

- cpu 0.999 [0.997, 1.001] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.004 [0.998, 1.011] |
| `Dash: read and write properties` | same | cpu 1.008 [1.001, 1.018] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.005 [0.998, 1.014] |
| `Dash.new: coerced properties` | same | cpu 1.007 [1.000, 1.013] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.002 [0.994, 1.011] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.006 [0.999, 1.013] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.025 [1.017, 1.031] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.012 [0.993, 1.029] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.011 [0.997, 1.024] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.001 [0.998, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 1.008 [1.002, 1.014] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.000 [0.993, 1.011] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.994 [0.984, 1.003] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.995 [0.986, 1.003] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.998 [0.993, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.023 [1.013, 1.033] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.000 [0.988, 1.017] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.010 [0.999, 1.020] |
| `Mash.new: a nested JSON response` | same | cpu 0.993 [0.988, 1.000] |
| `Mash: read keys as methods` | same | cpu 1.019 [1.010, 1.027] |
| `Mash: read keys with suffixes` | same | cpu 0.996 [0.991, 1.002] |
| `Mash: read keys with [] and dig` | same | cpu 1.010 [1.003, 1.019] |
| `Mash: write new keys as methods` | same | cpu 1.011 [1.007, 1.016] |
| `Mash: overwrite a key as a method` | same | cpu 1.000 [0.995, 1.006] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.982 [0.977, 0.987] |
| `Mash#deep_merge: a nested update` | same | cpu 0.995 [0.990, 1.001] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.985 [0.974, 0.995] |

Across the board:

- cpu 1.003 [1.000, 1.005] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

