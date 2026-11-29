<!-- duel status=passed -->
## yjit

### 🟢 Duel: 100% of benchmarks passed

Compared 57616aa (merged with `ctest/master-base`) with f608fb1 (where HEAD left `origin/ctest/master-base`).

<details>
<summary>Details: 27 benchmarks in 111s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.989 [0.980, 0.999] |
| `Dash: read and write properties` | same | cpu 1.008 [0.999, 1.017] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.996 [0.989, 1.007] |
| `Dash.new: coerced properties` | same | cpu 1.007 [0.998, 1.015] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.002 [0.991, 1.010] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.994 [0.988, 1.001] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.002 [0.996, 1.009] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.996 [0.985, 1.004] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.990 [0.982, 0.999] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.997 [0.992, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 1.010 [1.002, 1.017] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.002 [0.988, 1.013] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.008 [1.001, 1.022] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.008 [0.997, 1.019] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.996, 1.004] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.993 [0.984, 1.003] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.009 [0.997, 1.019] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.995 [0.991, 1.000] |
| `Mash.new: a nested JSON response` | same | cpu 1.007 [1.003, 1.010] |
| `Mash: read keys as methods` | same | cpu 1.008 [0.999, 1.018] |
| `Mash: read keys with suffixes` | same | cpu 1.006 [1.001, 1.011] |
| `Mash: read keys with [] and dig` | same | cpu 0.996 [0.989, 1.003] |
| `Mash: write new keys as methods` | same | cpu 1.008 [1.003, 1.013] |
| `Mash: overwrite a key as a method` | same | cpu 1.011 [1.008, 1.015] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.003 [0.998, 1.008] |
| `Mash#deep_merge: a nested update` | same | cpu 1.004 [1.001, 1.007] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.003 [0.998, 1.008] |

Across the board:

- cpu 1.002 [1.000, 1.004] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## zjit

### 🟢 Duel: 100% of benchmarks passed

Compared 57616aa (merged with `ctest/master-base`) with f608fb1 (where HEAD left `origin/ctest/master-base`).

<details>
<summary>Details: 27 benchmarks in 112s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.995 [0.989, 1.001] |
| `Dash: read and write properties` | same | cpu 0.993 [0.987, 0.999] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.004 [0.997, 1.011] |
| `Dash.new: coerced properties` | same | cpu 0.994 [0.990, 0.999] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.995 [0.989, 0.999] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.004 [0.996, 1.010] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.997 [0.993, 1.000] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.004 [0.997, 1.012] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.004 [0.996, 1.012] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.004 [1.001, 1.008] |
| `Mash.new: a flat Hash` | same | cpu 1.004 [1.002, 1.007] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.997, 1.005] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.006 [1.003, 1.011] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.008 [1.003, 1.012] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.003 [0.999, 1.007] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.994 [0.990, 0.999] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.998 [0.995, 1.001] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.002 [0.998, 1.006] |
| `Mash.new: a nested JSON response` | same | cpu 1.003 [0.999, 1.008] |
| `Mash: read keys as methods` | same | cpu 0.991 [0.987, 0.996] |
| `Mash: read keys with suffixes` | same | cpu 1.003 [1.000, 1.007] |
| `Mash: read keys with [] and dig` | same | cpu 0.997 [0.994, 1.000] |
| `Mash: write new keys as methods` | same | cpu 1.003 [1.000, 1.006] |
| `Mash: overwrite a key as a method` | same | cpu 1.004 [0.999, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.997 [0.993, 1.000] |
| `Mash#deep_merge: a nested update` | same | cpu 1.001 [0.996, 1.005] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.008 [1.000, 1.013] |

Across the board:

- cpu 1.001 [0.999, 1.002] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

