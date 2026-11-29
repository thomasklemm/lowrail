<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 117s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.999 [0.993, 1.005] |
| `Dash: read and write properties` | same | cpu 0.998 [0.989, 1.008] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.997 [0.990, 1.005] |
| `Dash.new: coerced properties` | same | cpu 0.998 [0.990, 1.005] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.000 [0.994, 1.008] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.000 [0.993, 1.005] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.998 [0.991, 1.006] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.998 [0.982, 1.012] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.001 [0.993, 1.011] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.997, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 1.002 [0.993, 1.011] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.002 [0.996, 1.008] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.001 [0.996, 1.008] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.001 [0.997, 1.006] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.998 [0.994, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.005 [0.998, 1.011] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.009 [0.999, 1.020] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.998 [0.995, 1.002] |
| `Mash.new: a nested JSON response` | same | cpu 1.000 [0.991, 1.010] |
| `Mash: read keys as methods` | same | cpu 0.998 [0.991, 1.007] |
| `Mash: read keys with suffixes` | same | cpu 0.998 [0.992, 1.006] |
| `Mash: read keys with [] and dig` | same | cpu 1.000 [0.995, 1.003] |
| `Mash: write new keys as methods` | same | cpu 1.001 [0.993, 1.011] |
| `Mash: overwrite a key as a method` | same | cpu 1.002 [0.996, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.998 [0.994, 1.003] |
| `Mash#deep_merge: a nested update` | same | cpu 1.004 [0.994, 1.013] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.995 [0.987, 1.003] |

Across the board:

- cpu 1.000 [0.996, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 111s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.987 [0.978, 0.995] |
| `Dash: read and write properties` | same | cpu 1.000 [0.994, 1.007] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.993 [0.982, 1.001] |
| `Dash.new: coerced properties` | same | cpu 1.001 [0.996, 1.006] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.002 [0.990, 1.010] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.992 [0.987, 0.997] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.004 [0.996, 1.011] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.998 [0.991, 1.008] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.990 [0.984, 0.998] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.998 [0.993, 1.004] |
| `Mash.new: a flat Hash` | same | cpu 1.012 [1.005, 1.018] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.011 [0.998, 1.024] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.008 [0.995, 1.013] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.004 [0.991, 1.014] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.996, 1.005] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.002 [0.994, 1.009] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.006 [0.997, 1.015] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.992 [0.988, 0.997] |
| `Mash.new: a nested JSON response` | same | cpu 1.005 [1.000, 1.010] |
| `Mash: read keys as methods` | same | cpu 1.006 [0.995, 1.016] |
| `Mash: read keys with suffixes` | same | cpu 1.007 [1.002, 1.011] |
| `Mash: read keys with [] and dig` | same | cpu 1.000 [0.992, 1.008] |
| `Mash: write new keys as methods` | same | cpu 1.008 [1.005, 1.012] |
| `Mash: overwrite a key as a method` | same | cpu 1.008 [1.003, 1.011] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.003 [0.997, 1.009] |
| `Mash#deep_merge: a nested update` | same | cpu 1.001 [0.996, 1.005] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.001 [0.994, 1.006] |

Across the board:

- cpu 1.001 [0.998, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 109s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.005 [1.000, 1.010] |
| `Dash: read and write properties` | same | cpu 0.994 [0.988, 0.999] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.999 [0.992, 1.006] |
| `Dash.new: coerced properties` | same | cpu 0.999 [0.995, 1.002] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.004 [0.997, 1.011] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.007 [1.001, 1.013] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.988 [0.982, 0.995] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.011 [1.000, 1.022] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.036 [1.027, 1.044] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.996 [0.991, 1.001] |
| `Mash.new: a flat Hash` | same | cpu 1.009 [1.003, 1.016] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.005 [0.996, 1.013] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.003 [0.992, 1.012] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.007 [0.995, 1.018] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.007 [1.000, 1.014] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.040 [1.034, 1.049] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.017 [1.011, 1.025] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.004 [0.999, 1.008] |
| `Mash.new: a nested JSON response` | same | cpu 0.997 [0.990, 1.004] |
| `Mash: read keys as methods` | same | cpu 1.011 [1.003, 1.019] |
| `Mash: read keys with suffixes` | same | cpu 1.004 [0.998, 1.010] |
| `Mash: read keys with [] and dig` | same | cpu 1.026 [1.019, 1.032] |
| `Mash: write new keys as methods` | same | cpu 0.992 [0.987, 0.998] |
| `Mash: overwrite a key as a method` | same | cpu 0.996 [0.990, 1.003] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.991 [0.976, 1.006] |
| `Mash#deep_merge: a nested update` | same | cpu 0.997 [0.991, 1.003] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.969 [0.962, 0.974] |

Across the board:

- cpu 1.003 [1.001, 1.005] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

