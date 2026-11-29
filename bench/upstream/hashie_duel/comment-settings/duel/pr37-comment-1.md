<!-- duel status=passed -->
## yjit

### 🟢 Duel: 100% of benchmarks passed

Compared 686cb03 (merged with `ctest/duel-base`) with 57616aa (where HEAD left `origin/ctest/duel-base`).

<details>
<summary>Details: 27 benchmarks in 113s, 1 unsettled</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `KeepOriginalKeys: read Symbol keys as methods` | unsettled | cpu 1.047 [1.039, 1.062] unsettled |
| `Dash.new: required properties and defaults` | same | cpu 1.020 [1.012, 1.026] |
| `Dash: read and write properties` | same | cpu 0.965 [0.956, 0.974] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.003 [0.993, 1.013] |
| `Dash.new: coerced properties` | same | cpu 1.010 [1.000, 1.016] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.004 [0.997, 1.014] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.993 [0.988, 0.997] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.993 [0.990, 0.997] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.020 [1.015, 1.029] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.999 [0.997, 1.001] |
| `Mash.new: a flat Hash` | same | cpu 0.988 [0.986, 0.990] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.002 [1.001, 1.004] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.001 [0.997, 1.004] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.003 [0.997, 1.005] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.001 [0.997, 1.004] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.016 [1.010, 1.023] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.005 [1.000, 1.010] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.000 [0.998, 1.003] |
| `Mash.new: a nested JSON response` | same | cpu 0.986 [0.983, 0.989] |
| `Mash: read keys as methods` | same | cpu 0.994 [0.988, 0.998] |
| `Mash: read keys with suffixes` | same | cpu 1.001 [0.999, 1.004] |
| `Mash: read keys with [] and dig` | same | cpu 1.007 [1.000, 1.012] |
| `Mash: write new keys as methods` | same | cpu 1.001 [0.995, 1.004] |
| `Mash: overwrite a key as a method` | same | cpu 1.002 [0.999, 1.004] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.005 [1.002, 1.010] |
| `Mash#deep_merge: a nested update` | same | cpu 0.988 [0.986, 0.992] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.970 [0.967, 0.975] |

An unsettled timing was too close to the limit to settle. It doesn't fail the run, but one that's unsettled in run after run is noisy.

Across the board:

- cpu 1.000 [0.999, 1.001] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## zjit

### 🟢 Duel: 100% of benchmarks passed

Compared 686cb03 (merged with `ctest/duel-base`) with 57616aa (where HEAD left `origin/ctest/duel-base`).

<details>
<summary>Details: 27 benchmarks in 109s</summary>

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Dash.new: required properties and defaults` | same | cpu 1.004 [0.999, 1.009] |
| `Dash: read and write properties` | same | cpu 0.997 [0.988, 1.004] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.997 [0.993, 1.002] |
| `Dash.new: coerced properties` | same | cpu 0.999 [0.993, 1.005] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.002 [0.998, 1.007] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.005 [1.000, 1.011] |
| `Mash: read keys given as Symbols as methods` | same | cpu 0.989 [0.981, 0.996] |
| `KeepOriginalKeys: read Symbol keys as methods` | same | cpu 0.996 [0.986, 1.006] |
| `KeepOriginalKeys: read String keys as methods` | same | cpu 1.029 [1.019, 1.039] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.995 [0.991, 0.999] |
| `Mash.new: a flat Hash` | same | cpu 1.010 [1.004, 1.016] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.995, 1.008] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.001 [0.992, 1.010] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.003 [0.992, 1.013] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.009 [1.004, 1.015] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.036 [1.031, 1.042] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.019 [1.010, 1.027] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.005 [1.001, 1.010] |
| `Mash.new: a nested JSON response` | same | cpu 0.997 [0.993, 1.001] |
| `Mash: read keys as methods` | same | cpu 1.006 [0.999, 1.013] |
| `Mash: read keys with suffixes` | same | cpu 1.002 [0.997, 1.008] |
| `Mash: read keys with [] and dig` | same | cpu 1.025 [1.020, 1.029] |
| `Mash: write new keys as methods` | same | cpu 0.995 [0.989, 0.999] |
| `Mash: overwrite a key as a method` | same | cpu 0.998 [0.991, 1.004] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.994 [0.981, 1.005] |
| `Mash#deep_merge: a nested update` | same | cpu 0.997 [0.993, 1.002] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.970 [0.963, 0.976] |

Across the board:

- cpu 1.002 [1.000, 1.003] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

