<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.003 [0.996, 1.010] |
| `Dash: read and write properties` | same | cpu 0.999 [0.989, 1.010] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.000 [0.992, 1.009] |
| `Dash.new: coerced properties` | same | cpu 1.000 [0.994, 1.006] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.004 [0.996, 1.012] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.002 [0.996, 1.007] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.002 [0.991, 1.017] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.001 [0.990, 1.009] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.996 [0.987, 1.004] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.003 [0.999, 1.007] |
| `Mash.new: a flat Hash` | same | cpu 1.004 [0.996, 1.012] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.996, 1.007] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.997 [0.992, 1.003] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.001 [0.995, 1.008] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.001 [0.996, 1.005] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 0.998 [0.987, 1.006] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.009 [0.993, 1.025] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.000 [0.992, 1.007] |
| `Mash.new: a nested JSON response` | same | cpu 1.007 [1.001, 1.014] |
| `Mash: read keys as methods` | same | cpu 1.002 [0.992, 1.014] |
| `Mash: read keys with suffixes` | same | cpu 1.004 [0.994, 1.013] |
| `Mash: read keys with [] and dig` | same | cpu 1.003 [0.991, 1.012] |
| `Mash: write new keys as methods` | same | cpu 1.002 [0.997, 1.008] |
| `Mash: overwrite a key as a method` | same | cpu 1.001 [0.993, 1.011] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.996 [0.988, 1.004] |
| `Mash#deep_merge: a nested update` | same | cpu 1.002 [0.996, 1.008] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.002 [0.992, 1.010] |

Across the board:

- cpu 1.001 [0.998, 1.005] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 114s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.997 [0.990, 1.004] |
| `Dash: read and write properties` | same | cpu 0.999 [0.985, 1.008] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.001 [0.990, 1.011] |
| `Dash.new: coerced properties` | same | cpu 1.002 [0.996, 1.008] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.996 [0.993, 1.001] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.993 [0.989, 0.998] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.995 [0.987, 1.001] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.984 [0.971, 0.994] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.003 [0.991, 1.011] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.995, 1.005] |
| `Mash.new: a flat Hash` | same | cpu 0.996 [0.993, 0.999] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.002 [0.989, 1.015] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.013 [1.001, 1.025] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.008 [0.995, 1.023] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.998 [0.994, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.003 [0.997, 1.009] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.999 [0.995, 1.004] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.994 [0.990, 0.997] |
| `Mash.new: a nested JSON response` | same | cpu 1.002 [0.996, 1.007] |
| `Mash: read keys as methods` | same | cpu 1.004 [0.999, 1.009] |
| `Mash: read keys with suffixes` | same | cpu 1.000 [0.995, 1.005] |
| `Mash: read keys with [] and dig` | same | cpu 1.002 [0.996, 1.008] |
| `Mash: write new keys as methods` | same | cpu 0.999 [0.995, 1.003] |
| `Mash: overwrite a key as a method` | same | cpu 0.992 [0.986, 0.998] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.008 [1.002, 1.014] |
| `Mash#deep_merge: a nested update` | same | cpu 1.001 [0.994, 1.008] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.994 [0.987, 1.002] |

Across the board:

- cpu 0.999 [0.997, 1.001] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 115s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 0.984 [0.981, 0.988] |
| `Dash: read and write properties` | same | cpu 1.000 [0.994, 1.006] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.988 [0.980, 0.997] |
| `Dash.new: coerced properties` | same | cpu 1.006 [1.000, 1.013] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.000 [0.994, 1.006] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.003 [0.998, 1.007] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.019 [1.016, 1.023] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.993 [0.983, 1.003] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.002 [0.998, 1.007] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.002 [1.000, 1.004] |
| `Mash.new: a flat Hash` | same | cpu 1.000 [0.995, 1.002] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.002 [0.998, 1.006] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.002 [0.999, 1.005] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.998 [0.994, 1.000] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.000 [0.997, 1.003] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.001 [0.997, 1.006] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.997 [0.992, 1.002] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.003 [0.998, 1.008] |
| `Mash.new: a nested JSON response` | same | cpu 1.005 [1.001, 1.011] |
| `Mash: read keys as methods` | same | cpu 1.005 [0.998, 1.012] |
| `Mash: read keys with suffixes` | same | cpu 1.002 [1.000, 1.005] |
| `Mash: read keys with [] and dig` | same | cpu 1.006 [1.003, 1.009] |
| `Mash: write new keys as methods` | same | cpu 1.000 [0.996, 1.003] |
| `Mash: overwrite a key as a method` | same | cpu 1.001 [0.997, 1.004] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.993 [0.990, 0.995] |
| `Mash#deep_merge: a nested update` | same | cpu 1.006 [1.001, 1.011] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.996 [0.985, 1.003] |

Across the board:

- cpu 1.001 [0.999, 1.002] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

