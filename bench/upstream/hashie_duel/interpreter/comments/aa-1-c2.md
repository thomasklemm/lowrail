<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.001 [0.993, 1.008] |
| `Dash: read and write properties` | same | cpu 0.998 [0.991, 1.009] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.997 [0.990, 1.004] |
| `Dash.new: coerced properties` | same | cpu 1.000 [0.993, 1.008] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.003 [0.996, 1.011] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.001 [0.996, 1.008] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.004 [0.992, 1.015] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.999 [0.990, 1.008] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.002 [0.992, 1.012] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.998 [0.994, 1.004] |
| `Mash.new: a flat Hash` | same | cpu 1.005 [0.996, 1.013] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.000 [0.993, 1.007] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.001 [0.995, 1.007] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.001 [0.995, 1.006] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.995, 1.006] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.995 [0.985, 1.007] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.005 [0.993, 1.017] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.998 [0.993, 1.004] |
| `Mash.new: a nested JSON response` | same | cpu 1.000 [0.993, 1.009] |
| `Mash: read keys as methods` | same | cpu 0.998 [0.987, 1.008] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.995, 1.007] |
| `Mash: read keys with [] and dig` | same | cpu 1.006 [0.998, 1.015] |
| `Mash: write new keys as methods` | same | cpu 1.001 [0.992, 1.012] |
| `Mash: overwrite a key as a method` | same | cpu 1.001 [0.992, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.003 [0.995, 1.009] |
| `Mash#deep_merge: a nested update` | same | cpu 1.004 [0.998, 1.010] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.001 [0.996, 1.009] |

Across the board:

- cpu 1.001 [0.998, 1.004] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 112s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.981 [0.976, 0.989] |
| `Dash: read and write properties` | same | cpu 1.002 [0.994, 1.009] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.990 [0.983, 0.997] |
| `Dash.new: coerced properties` | same | cpu 1.000 [0.990, 1.007] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.001 [0.989, 1.012] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.993 [0.986, 1.000] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.996 [0.990, 1.002] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.992 [0.982, 1.002] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.987 [0.980, 0.994] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.999 [0.994, 1.005] |
| `Mash.new: a flat Hash` | same | cpu 1.013 [1.006, 1.020] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.996 [0.985, 1.005] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.009 [1.005, 1.013] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.007 [0.998, 1.018] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.996, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.998 [0.991, 1.008] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.013 [1.000, 1.025] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.992 [0.986, 0.998] |
| `Mash.new: a nested JSON response` | same | cpu 1.004 [1.001, 1.007] |
| `Mash: read keys as methods` | same | cpu 1.002 [0.996, 1.010] |
| `Mash: read keys with suffixes` | same | cpu 1.011 [1.006, 1.015] |
| `Mash: read keys with [] and dig` | same | cpu 0.994 [0.985, 1.004] |
| `Mash: write new keys as methods` | same | cpu 1.014 [1.009, 1.019] |
| `Mash: overwrite a key as a method` | same | cpu 1.007 [1.002, 1.010] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.023 [1.018, 1.029] |
| `Mash#deep_merge: a nested update` | same | cpu 1.001 [0.998, 1.006] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.999 [0.991, 1.007] |

Across the board:

- cpu 1.001 [0.999, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 115s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.987 [0.983, 0.991] |
| `Dash: read and write properties` | same | cpu 0.999 [0.992, 1.007] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.996 [0.987, 1.004] |
| `Dash.new: coerced properties` | same | cpu 1.009 [1.004, 1.014] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.000 [0.994, 1.008] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.004 [0.999, 1.008] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.021 [1.016, 1.025] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.997 [0.988, 1.006] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.998 [0.989, 1.006] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.002 [0.999, 1.004] |
| `Mash.new: a flat Hash` | same | cpu 1.000 [0.997, 1.003] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.002 [0.998, 1.005] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.002 [1.000, 1.005] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.997 [0.995, 0.999] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.999 [0.996, 1.002] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.004 [0.998, 1.008] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.989 [0.982, 0.997] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.000 [0.994, 1.006] |
| `Mash.new: a nested JSON response` | same | cpu 1.006 [1.001, 1.011] |
| `Mash: read keys as methods` | same | cpu 1.008 [1.001, 1.014] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.999, 1.004] |
| `Mash: read keys with [] and dig` | same | cpu 1.011 [1.007, 1.014] |
| `Mash: write new keys as methods` | same | cpu 0.999 [0.995, 1.002] |
| `Mash: overwrite a key as a method` | same | cpu 0.998 [0.994, 1.001] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.988 [0.985, 0.991] |
| `Mash#deep_merge: a nested update` | same | cpu 1.004 [0.999, 1.007] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.997 [0.992, 1.005] |

Across the board:

- cpu 1.001 [0.999, 1.002] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

