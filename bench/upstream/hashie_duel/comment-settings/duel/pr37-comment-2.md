<!-- duel status=passed -->
## yjit

### 🟢 Duel: 100% of benchmarks passed

Compared 4496280 (merged with `ctest/duel-base`) with 57616aa (where HEAD left `origin/ctest/duel-base`).

<details>
<summary>Details: 27 benchmarks in 111s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.000 [0.994, 1.008] |
| `Dash: read and write properties` | same | cpu 1.009 [0.999, 1.023] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.000 [0.994, 1.005] |
| `Dash.new: coerced properties` | same | cpu 1.001 [0.997, 1.005] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.995 [0.990, 0.999] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.992 [0.987, 0.997] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.003 [0.996, 1.010] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.991 [0.980, 1.005] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.009 [0.996, 1.015] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.999 [0.995, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 0.996 [0.993, 0.999] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.997 [0.994, 1.000] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.996 [0.993, 0.999] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.000 [0.996, 1.003] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.002 [0.997, 1.006] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.000 [0.995, 1.007] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.001 [0.994, 1.009] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.000 [0.994, 1.006] |
| `Mash.new: a nested JSON response` | same | cpu 1.002 [0.997, 1.006] |
| `Mash: read keys as methods` | same | cpu 1.008 [1.000, 1.014] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.997, 1.004] |
| `Mash: read keys with [] and dig` | same | cpu 1.003 [0.997, 1.011] |
| `Mash: write new keys as methods` | same | cpu 1.010 [1.006, 1.014] |
| `Mash: overwrite a key as a method` | same | cpu 1.005 [1.001, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.997 [0.990, 1.003] |
| `Mash#deep_merge: a nested update` | same | cpu 1.003 [0.998, 1.007] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.998 [0.991, 1.006] |

Across the board:

- cpu 1.001 [0.999, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## zjit

### 🟢 Duel: 100% of benchmarks passed

Compared 4496280 (merged with `ctest/duel-base`) with 57616aa (where HEAD left `origin/ctest/duel-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.996 [0.989, 1.003] |
| `Dash: read and write properties` | same | cpu 1.001 [0.992, 1.011] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.994 [0.984, 1.003] |
| `Dash.new: coerced properties` | same | cpu 0.990 [0.982, 0.998] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.000 [0.992, 1.008] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.002 [0.991, 1.011] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.994 [0.988, 1.001] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.005 [0.993, 1.017] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.014 [1.003, 1.024] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.009 [1.003, 1.016] |
| `Mash.new: a flat Hash` | same | cpu 1.007 [0.999, 1.015] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.000 [0.990, 1.011] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.999 [0.989, 1.010] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.003 [0.989, 1.017] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.004 [0.997, 1.012] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.996 [0.988, 1.003] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.987 [0.978, 0.995] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.009 [1.002, 1.016] |
| `Mash.new: a nested JSON response` | same | cpu 1.004 [0.997, 1.010] |
| `Mash: read keys as methods` | same | cpu 0.990 [0.984, 0.997] |
| `Mash: read keys with suffixes` | same | cpu 1.002 [0.992, 1.011] |
| `Mash: read keys with [] and dig` | same | cpu 1.008 [1.001, 1.015] |
| `Mash: write new keys as methods` | same | cpu 0.996 [0.987, 1.004] |
| `Mash: overwrite a key as a method` | same | cpu 1.006 [0.996, 1.016] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.992 [0.984, 1.001] |
| `Mash#deep_merge: a nested update` | same | cpu 1.004 [0.998, 1.013] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.009 [1.000, 1.017] |

Across the board:

- cpu 1.001 [0.999, 1.004] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

