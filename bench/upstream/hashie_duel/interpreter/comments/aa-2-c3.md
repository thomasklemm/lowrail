<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.996 [0.988, 1.003] |
| `Dash: read and write properties` | same | cpu 1.001 [0.990, 1.012] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.004 [0.996, 1.014] |
| `Dash.new: coerced properties` | same | cpu 1.000 [0.992, 1.008] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.002 [0.994, 1.011] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.998 [0.993, 1.004] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.001 [0.987, 1.014] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.998 [0.989, 1.008] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.997 [0.987, 1.005] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.001 [0.996, 1.005] |
| `Mash.new: a flat Hash` | same | cpu 1.003 [0.995, 1.011] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.999 [0.993, 1.005] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.000 [0.993, 1.007] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.001 [0.994, 1.007] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.002 [0.998, 1.008] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.001 [0.993, 1.010] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.012 [0.995, 1.027] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.996 [0.986, 1.006] |
| `Mash.new: a nested JSON response` | same | cpu 1.003 [0.996, 1.008] |
| `Mash: read keys as methods` | same | cpu 0.999 [0.987, 1.008] |
| `Mash: read keys with suffixes` | same | cpu 1.003 [0.996, 1.010] |
| `Mash: read keys with [] and dig` | same | cpu 1.006 [0.995, 1.015] |
| `Mash: write new keys as methods` | same | cpu 1.003 [0.992, 1.013] |
| `Mash: overwrite a key as a method` | same | cpu 1.001 [0.992, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.002 [0.992, 1.011] |
| `Mash#deep_merge: a nested update` | same | cpu 1.002 [0.995, 1.010] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.003 [0.995, 1.013] |

Across the board:

- cpu 1.001 [0.998, 1.005] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 109s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.004 [0.990, 1.018] |
| `Dash: read and write properties` | same | cpu 1.009 [0.991, 1.025] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.999 [0.988, 1.009] |
| `Dash.new: coerced properties` | same | cpu 1.001 [0.995, 1.010] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.006 [1.001, 1.011] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.998 [0.992, 1.003] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.989 [0.976, 1.005] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.017 [0.989, 1.036] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.992 [0.981, 1.001] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.001 [0.997, 1.005] |
| `Mash.new: a flat Hash` | same | cpu 1.023 [1.012, 1.032] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.986, 1.019] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.002 [0.990, 1.014] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.994 [0.981, 1.014] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.003 [0.996, 1.010] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.004 [0.994, 1.013] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.971 [0.961, 0.996] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.998 [0.992, 1.002] |
| `Mash.new: a nested JSON response` | same | cpu 1.006 [0.999, 1.012] |
| `Mash: read keys as methods` | same | cpu 1.033 [1.020, 1.046] |
| `Mash: read keys with suffixes` | same | cpu 1.003 [0.999, 1.008] |
| `Mash: read keys with [] and dig` | same | cpu 0.992 [0.986, 1.002] |
| `Mash: write new keys as methods` | same | cpu 1.008 [1.003, 1.013] |
| `Mash: overwrite a key as a method` | same | cpu 0.997 [0.993, 1.002] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.038 [1.030, 1.047] |
| `Mash#deep_merge: a nested update` | same | cpu 1.001 [0.994, 1.009] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.998 [0.992, 1.006] |

Across the board:

- cpu 1.002 [1.000, 1.005] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.985 [0.981, 0.989] |
| `Dash: read and write properties` | same | cpu 1.000 [0.993, 1.006] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.996 [0.988, 1.005] |
| `Dash.new: coerced properties` | same | cpu 1.007 [1.002, 1.014] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.998 [0.993, 1.007] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.002 [0.997, 1.007] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.018 [1.014, 1.023] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.002 [0.992, 1.012] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.002 [0.996, 1.008] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.001 [0.998, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 1.004 [1.000, 1.008] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.998, 1.004] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.003 [1.001, 1.005] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.998 [0.996, 1.001] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.996, 1.004] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.009 [1.004, 1.015] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.992 [0.985, 0.999] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.002 [0.996, 1.008] |
| `Mash.new: a nested JSON response` | same | cpu 1.007 [1.002, 1.012] |
| `Mash: read keys as methods` | same | cpu 1.011 [1.005, 1.018] |
| `Mash: read keys with suffixes` | same | cpu 1.000 [0.997, 1.003] |
| `Mash: read keys with [] and dig` | same | cpu 1.003 [0.998, 1.006] |
| `Mash: write new keys as methods` | same | cpu 1.006 [1.003, 1.009] |
| `Mash: overwrite a key as a method` | same | cpu 1.002 [0.999, 1.005] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.994 [0.991, 0.996] |
| `Mash#deep_merge: a nested update` | same | cpu 1.003 [0.999, 1.007] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.998 [0.991, 1.008] |

Across the board:

- cpu 1.002 [1.000, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

