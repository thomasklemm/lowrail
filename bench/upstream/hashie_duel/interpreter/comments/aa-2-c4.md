<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 113s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.000 [0.990, 1.011] |
| `Dash: read and write properties` | same | cpu 1.000 [0.989, 1.014] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.999 [0.989, 1.009] |
| `Dash.new: coerced properties` | same | cpu 0.994 [0.984, 1.005] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.003 [0.990, 1.018] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.996 [0.989, 1.002] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.001 [0.995, 1.010] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.005 [0.997, 1.016] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.004 [0.993, 1.013] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.002 [0.992, 1.013] |
| `Mash.new: a flat Hash` | same | cpu 0.998 [0.991, 1.007] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.995, 1.006] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.999 [0.988, 1.010] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.004 [0.995, 1.013] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.996, 1.005] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.003 [0.993, 1.013] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.009 [0.993, 1.023] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.000 [0.981, 1.015] |
| `Mash.new: a nested JSON response` | same | cpu 0.997 [0.989, 1.008] |
| `Mash: read keys as methods` | same | cpu 1.005 [0.989, 1.022] |
| `Mash: read keys with suffixes` | same | cpu 1.006 [0.999, 1.015] |
| `Mash: read keys with [] and dig` | same | cpu 1.000 [0.995, 1.007] |
| `Mash: write new keys as methods` | same | cpu 1.000 [0.994, 1.006] |
| `Mash: overwrite a key as a method` | same | cpu 1.004 [0.994, 1.014] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.000 [0.994, 1.007] |
| `Mash#deep_merge: a nested update` | same | cpu 0.996 [0.991, 1.003] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.002 [0.995, 1.010] |

Across the board:

- cpu 1.001 [0.999, 1.004] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 111s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.992 [0.987, 0.997] |
| `Dash: read and write properties` | same | cpu 0.996 [0.989, 1.007] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.996 [0.988, 1.000] |
| `Dash.new: coerced properties` | same | cpu 0.997 [0.994, 1.001] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.999 [0.994, 1.004] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.994 [0.991, 0.998] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.002 [0.996, 1.006] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.978 [0.961, 0.987] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.002 [0.992, 1.009] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.997, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 0.994 [0.991, 0.996] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.993 [0.992, 0.995] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.999 [0.997, 1.002] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.998 [0.995, 1.001] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.999 [0.996, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.007 [1.001, 1.011] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.999 [0.994, 1.004] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.998 [0.994, 1.001] |
| `Mash.new: a nested JSON response` | same | cpu 1.002 [0.998, 1.006] |
| `Mash: read keys as methods` | same | cpu 1.007 [1.002, 1.013] |
| `Mash: read keys with suffixes` | same | cpu 1.002 [0.999, 1.005] |
| `Mash: read keys with [] and dig` | same | cpu 1.001 [0.996, 1.005] |
| `Mash: write new keys as methods` | same | cpu 1.007 [1.004, 1.010] |
| `Mash: overwrite a key as a method` | same | cpu 1.006 [1.002, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.997 [0.992, 1.001] |
| `Mash#deep_merge: a nested update` | same | cpu 1.002 [0.999, 1.006] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.994 [0.990, 0.999] |

Across the board:

- cpu 0.999 [0.997, 1.000] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared 689d15c (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 115s, 1 unsettled</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Mash: read keys with [] and dig` | unsettled | cpu 1.039 [1.010, 1.055] unsettled |
| `Dash.new: required properties and defaults` | same | cpu 0.986 [0.982, 0.990] |
| `Dash: read and write properties` | same | cpu 1.004 [0.997, 1.012] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.996 [0.985, 1.007] |
| `Dash.new: coerced properties` | same | cpu 1.007 [1.002, 1.013] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.997 [0.988, 1.003] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.998 [0.994, 1.004] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.020 [1.016, 1.023] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.994 [0.988, 1.002] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.002 [0.998, 1.008] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.002 [1.001, 1.005] |
| `Mash.new: a flat Hash` | same | cpu 1.002 [0.998, 1.007] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.002 [0.999, 1.005] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.004 [1.002, 1.009] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.000 [0.997, 1.004] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.997, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.008 [0.997, 1.017] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.998 [0.990, 1.006] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.999 [0.993, 1.006] |
| `Mash.new: a nested JSON response` | same | cpu 1.008 [1.003, 1.013] |
| `Mash: read keys as methods` | same | cpu 1.014 [1.008, 1.021] |
| `Mash: read keys with suffixes` | same | cpu 1.003 [1.000, 1.007] |
| `Mash: write new keys as methods` | same | cpu 1.002 [0.998, 1.010] |
| `Mash: overwrite a key as a method` | same | cpu 1.002 [0.996, 1.008] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.009 [1.007, 1.013] |
| `Mash#deep_merge: a nested update` | same | cpu 1.006 [1.001, 1.012] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.005 [0.998, 1.018] |

An unsettled timing was too close to the limit to settle. It doesn't fail the run, but one that's unsettled in run after run is noisy.

Across the board:

- cpu 1.003 [1.001, 1.006] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

