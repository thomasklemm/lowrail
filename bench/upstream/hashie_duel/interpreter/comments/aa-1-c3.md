<!-- duel status=passed -->
## Interpreter

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 112s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.002 [0.994, 1.009] |
| `Dash: read and write properties` | same | cpu 1.003 [0.991, 1.016] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.997 [0.988, 1.006] |
| `Dash.new: coerced properties` | same | cpu 1.001 [0.992, 1.008] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.002 [0.995, 1.010] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.000 [0.994, 1.005] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.997 [0.985, 1.009] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.997 [0.986, 1.008] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 0.999 [0.988, 1.011] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.001 [0.996, 1.006] |
| `Mash.new: a flat Hash` | same | cpu 0.998 [0.990, 1.007] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.000 [0.994, 1.006] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.000 [0.993, 1.007] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.998 [0.993, 1.003] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.002 [0.997, 1.007] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.002 [0.991, 1.011] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.005 [0.992, 1.017] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.003 [0.997, 1.008] |
| `Mash.new: a nested JSON response` | same | cpu 1.000 [0.992, 1.010] |
| `Mash: read keys as methods` | same | cpu 0.998 [0.988, 1.009] |
| `Mash: read keys with suffixes` | same | cpu 1.000 [0.993, 1.008] |
| `Mash: read keys with [] and dig` | same | cpu 0.998 [0.990, 1.007] |
| `Mash: write new keys as methods` | same | cpu 0.995 [0.987, 1.003] |
| `Mash: overwrite a key as a method` | same | cpu 0.997 [0.991, 1.004] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.999 [0.992, 1.005] |
| `Mash#deep_merge: a nested update` | same | cpu 0.999 [0.991, 1.006] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.001 [0.991, 1.012] |

Across the board:

- cpu 1.000 [0.996, 1.004] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 115s, 1 unsettled</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `KeepOriginalKeys: read Symbol keys as methods` | unsettled | cpu 1.034 [1.019, 1.065] unsettled |
| `Dash.new: required properties and defaults` | same | cpu 1.020 [1.015, 1.025] |
| `Dash: read and write properties` | same | cpu 0.962 [0.951, 0.972] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.999 [0.987, 1.007] |
| `Dash.new: coerced properties` | same | cpu 1.013 [1.008, 1.018] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.003 [0.995, 1.011] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.994 [0.990, 0.998] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.992 [0.989, 0.995] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.013 [1.006, 1.017] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.999 [0.996, 1.002] |
| `Mash.new: a flat Hash` | same | cpu 0.987 [0.985, 0.990] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.003 [1.002, 1.004] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.001 [1.000, 1.003] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.002 [1.000, 1.004] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.001 [0.997, 1.004] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.019 [1.013, 1.025] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.992 [0.986, 0.999] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.997 [0.993, 1.000] |
| `Mash.new: a nested JSON response` | same | cpu 0.988 [0.985, 0.991] |
| `Mash: read keys as methods` | same | cpu 0.996 [0.992, 0.999] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.998, 1.005] |
| `Mash: read keys with [] and dig` | same | cpu 1.002 [0.996, 1.007] |
| `Mash: write new keys as methods` | same | cpu 0.999 [0.996, 1.003] |
| `Mash: overwrite a key as a method` | same | cpu 1.001 [0.997, 1.004] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.006 [1.002, 1.011] |
| `Mash#deep_merge: a nested update` | same | cpu 0.988 [0.985, 0.992] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.972 [0.968, 0.976] |

An unsettled timing was too close to the limit to settle. It doesn't fail the run, but one that's unsettled in run after run is noisy.

Across the board:

- cpu 0.999 [0.998, 1.000] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🟢 Duel: 100% of benchmarks passed

Compared ca9ee76 (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

<details>
<summary>Details: 27 benchmarks in 111s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.006 [1.000, 1.011] |
| `Dash: read and write properties` | same | cpu 0.996 [0.987, 1.004] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.998 [0.989, 1.007] |
| `Dash.new: coerced properties` | same | cpu 1.002 [0.994, 1.008] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.000 [0.991, 1.009] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.001 [0.995, 1.007] |
| `Mash: read keys given as Symbols as methods` | same | cpu 1.027 [1.022, 1.031] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 1.005 [0.989, 1.019] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.005 [0.991, 1.020] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.996, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 1.002 [0.992, 1.009] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.991 [0.984, 0.999] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.995 [0.986, 1.002] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.996 [0.988, 1.005] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.001 [0.997, 1.005] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.017 [1.009, 1.026] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.991 [0.982, 1.001] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.015 [1.004, 1.026] |
| `Mash.new: a nested JSON response` | same | cpu 0.992 [0.986, 0.997] |
| `Mash: read keys as methods` | same | cpu 1.028 [1.021, 1.035] |
| `Mash: read keys with suffixes` | same | cpu 0.993 [0.989, 0.998] |
| `Mash: read keys with [] and dig` | same | cpu 1.001 [0.990, 1.010] |
| `Mash: write new keys as methods` | same | cpu 1.006 [0.999, 1.011] |
| `Mash: overwrite a key as a method` | same | cpu 0.994 [0.989, 0.999] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.990 [0.984, 0.995] |
| `Mash#deep_merge: a nested update` | same | cpu 0.993 [0.988, 0.998] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.986 [0.978, 1.003] |

Across the board:

- cpu 1.000 [0.998, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

