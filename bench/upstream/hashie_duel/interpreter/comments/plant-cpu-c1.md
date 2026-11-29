<!-- duel status=failed -->
## Interpreter

### 🔻 Duel: 5 benchmarks failed

Compared 37681bd (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

| Benchmark | Failure | Most extra CPU in |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | cpu +59.2% | `Hashie::Mash#key?` +21.5% |
| `KeepOriginalKeys: read Symbol keys as methods` | cpu +57.5% | `Hashie::Mash#key?` +18.2% |
| `KeepOriginalKeys: read String keys as methods` | cpu +62.3% | `Hashie::Extensions::Mash::KeepOriginalKeys#convert_key` +17.9% |
| `Mash: read keys as methods` | cpu +56.0% | `Hashie::Mash#key?` +15.4% |
| `Mash: read keys with suffixes` | cpu +6.0% | `Hashie::Mash#convert_key` +3.3% |

<details>
<summary>Details: 27 benchmarks in 230s</summary>

**`Mash: read keys given as Symbols as methods`**: worse cpu in every measurement

```text
cpu: 1.45µs → 2.315µs an iteration (1.59x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +21.5%  +45.8%  Hashie::Mash#key?
   +16.2%  +16.2%  Hashie::Mash#convert_key
   +11.9%  +53.5%  Hashie::Mash#method_missing
    +7.8%  +63.4%  block in <top (required)>
    +7.8%   +7.8%  Hash#key?
    +1.6%   +2.1%  Duel::Context#once
    +0.5%   +0.5%  Duel::Harness#once
    +0.2%   +0.2%  Hash#default_proc
    +2.7%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read Symbol keys as methods`**: worse cpu in every measurement

```text
cpu: 1.182µs → 1.862µs an iteration (1.57x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +18.2%  +35.9%  Hashie::Mash#key?
   +14.6%  +15.5%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
   +10.2%  +46.1%  Hashie::Mash#method_missing
    +8.0%  +52.9%  block in <top (required)>
    +3.4%   +3.4%  Hash#key?
    +1.2%   +1.2%  Hash#default_proc
    +0.5%   +0.0%  Hashie::Mash#custom_reader
    +0.2%  +53.2%  Method#call
    +3.2%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read String keys as methods`**: worse cpu in every measurement

```text
cpu: 2.085µs → 3.377µs an iteration (1.62x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +17.9%  +33.0%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
   +14.1%  +14.1%  Hash#key?
   +12.6%  +60.2%  Hashie::Mash#method_missing
    +9.1%  +46.9%  Hashie::Mash#key?
    +4.8%   +6.0%  Hashie::Extensions::Mash::KeepOriginalKeys#_convert
    +3.0%  +65.5%  block in <top (required)>
    +3.0%   +2.3%  Duel::Context#once
    +1.5%  +67.0%  Method#call
    +1.3%          in garbage collection, apart from the code
```

**`Mash: read keys as methods`**: worse cpu in every measurement

```text
cpu: 1.637µs → 2.559µs an iteration (1.56x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +15.4%  +47.7%  Hashie::Mash#key?
   +14.5%  +17.4%  Hashie::Mash#convert_key
   +12.8%  +12.8%  Hash#key?
    +4.9%  +49.7%  Hashie::Mash#method_missing
    +2.9%   +2.9%  Kernel#is_a?
    +1.1%  +51.0%  Method#call
    +0.9%  +49.9%  block in <top (required)>
    +0.9%   +0.9%  Hash#[]
    -0.7%          in garbage collection, apart from the code
```

**`Mash: read keys with suffixes`**: worse cpu in every measurement

```text
cpu: 2.812µs → 2.981µs an iteration (1.06x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
    +3.3%   +4.1%  Hashie::Mash#convert_key
    +2.3%   +2.3%  String#end_with?
    +1.8%   +6.2%  Hashie::Mash#method_missing
    +1.2%   +1.2%  Kernel#respond_to?
    +1.0%   +1.0%  Hash#[]
    +0.7%   +3.6%  Hashie::Mash#key?
    +0.7%   +0.7%  String#[]
    +0.2%   +0.2%  Kernel#block_given?
    +1.0%          in garbage collection, apart from the code
```

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | **regressed** | cpu 1.592 [1.576, 1.610] slower |
| `KeepOriginalKeys: read Symbol keys as methods` | **regressed** | cpu 1.575 [1.560, 1.588] slower |
| `KeepOriginalKeys: read String keys as methods` | **regressed** | cpu 1.623 [1.604, 1.643] slower |
| `Mash: read keys as methods` | **regressed** | cpu 1.560 [1.543, 1.572] slower |
| `Mash: read keys with suffixes` | **regressed** | cpu 1.060 [1.054, 1.065] slower |
| `Dash.new: required properties and defaults` | same | cpu 1.000 [0.993, 1.008] |
| `Dash: read and write properties` | same | cpu 1.003 [0.994, 1.010] |
| `Trash.new: renamed and transformed properties` | same | cpu 0.998 [0.992, 1.006] |
| `Dash.new: coerced properties` | same | cpu 1.006 [0.995, 1.019] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.997 [0.991, 1.003] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.999 [0.990, 1.009] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.995, 1.005] |
| `Mash.new: a flat Hash` | same | cpu 1.000 [0.992, 1.008] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.001 [0.988, 1.014] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.999 [0.986, 1.012] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.002 [0.994, 1.014] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.998 [0.990, 1.007] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.006 [0.997, 1.014] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.000 [0.989, 1.009] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.003 [0.995, 1.011] |
| `Mash.new: a nested JSON response` | same | cpu 1.001 [0.993, 1.009] |
| `Mash: read keys with [] and dig` | same | cpu 1.000 [0.993, 1.006] |
| `Mash: write new keys as methods` | same | cpu 0.996 [0.988, 1.004] |
| `Mash: overwrite a key as a method` | same | cpu 1.000 [0.992, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.998 [0.989, 1.005] |
| `Mash#deep_merge: a nested update` | same | cpu 0.998 [0.988, 1.008] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.002 [0.996, 1.008] |

Across the board:

- cpu 1.006 [1.003, 1.009] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🔻 Duel: 4 benchmarks failed

Compared 37681bd (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

| Benchmark | Failure | Most extra CPU in |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | cpu +34.6% | `Hash#key?` +17.4% |
| `KeepOriginalKeys: read Symbol keys as methods` | cpu +40.8% | `Hash#key?` +17.9% |
| `KeepOriginalKeys: read String keys as methods` | cpu +54.8% | `Hash#key?` +20.3% |
| `Mash: read keys as methods` | cpu +40.7% | `Hash#key?` +24.1% |

<details>
<summary>Details: 27 benchmarks in 232s</summary>

**`Mash: read keys given as Symbols as methods`**: worse cpu in every measurement

```text
cpu: 1.172µs → 1.577µs an iteration (1.35x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +17.4%  +17.4%  Hash#key?
    +6.7%   +6.7%  Hashie::Mash#convert_key
    +6.5%  +33.9%  Hashie::Mash#method_missing
    +2.9%  +27.4%  Hashie::Mash#key?
    +1.8%   +1.8%  Hash#[]
    +0.5%  +32.7%  Method#call
```

**`KeepOriginalKeys: read Symbol keys as methods`**: worse cpu in every measurement

```text
cpu: 1.027µs → 1.431µs an iteration (1.41x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +17.9%  +17.9%  Hash#key?
    +8.8%  +25.5%  Hashie::Mash#key?
    +3.8%  +27.7%  Hashie::Mash#method_missing
    +1.1%   +8.8%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +0.7%  +28.6%  block in <top (required)>
    +0.4%   +0.4%  Duel::Harness#once
    +0.2%  +28.8%  Method#call
    +0.2%   +0.2%  Hash#default_proc
    +0.9%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read String keys as methods`**: worse cpu in every measurement

```text
cpu: 1.664µs → 2.576µs an iteration (1.55x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +20.3%  +20.3%  Hash#key?
    +7.8%   +7.8%  Hashie::Extensions::Mash::KeepOriginalKeys#_convert
    +5.6%  +42.3%  Hashie::Mash#method_missing
    +5.4%  +26.6%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +4.1%  +36.3%  Hashie::Mash#key?
    +0.6%  +43.2%  block in <top (required)>
    +0.4%   +0.4%  Duel::Harness#once
    +2.2%          in garbage collection, apart from the code
```

**`Mash: read keys as methods`**: worse cpu in every measurement

```text
cpu: 1.373µs → 1.929µs an iteration (1.41x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +24.1%  +24.1%  Hash#key?
    +6.7%   +6.7%  Hashie::Mash#convert_key
    +5.7%  +39.7%  Hashie::Mash#method_missing
    +4.5%  +35.6%  Hashie::Mash#key?
    +0.2%   +0.2%  Hash#default_proc
    +8.7%          in garbage collection, apart from the code
```

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | **regressed** | cpu 1.346 [1.342, 1.352] slower |
| `KeepOriginalKeys: read Symbol keys as methods` | **regressed** | cpu 1.408 [1.378, 1.424] slower |
| `KeepOriginalKeys: read String keys as methods` | **regressed** | cpu 1.548 [1.537, 1.560] slower |
| `Mash: read keys as methods` | **regressed** | cpu 1.407 [1.400, 1.416] slower |
| `Dash.new: required properties and defaults` | same | cpu 1.024 [1.016, 1.034] |
| `Dash: read and write properties` | same | cpu 0.966 [0.957, 0.976] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.002 [0.991, 1.011] |
| `Dash.new: coerced properties` | same | cpu 1.011 [1.005, 1.017] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.009 [1.000, 1.019] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.994 [0.990, 0.998] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.997 [0.993, 1.000] |
| `Mash.new: a flat Hash` | same | cpu 0.997 [0.995, 0.999] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.005 [1.003, 1.006] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.002 [0.999, 1.003] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.004 [0.999, 1.008] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.001 [0.998, 1.005] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.022 [1.016, 1.027] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.005 [0.999, 1.012] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.003 [0.999, 1.007] |
| `Mash.new: a nested JSON response` | same | cpu 0.990 [0.987, 0.993] |
| `Mash: read keys with suffixes` | same | cpu 1.042 [1.039, 1.044] |
| `Mash: read keys with [] and dig` | same | cpu 1.027 [1.021, 1.033] |
| `Mash: write new keys as methods` | same | cpu 1.014 [1.004, 1.016] |
| `Mash: overwrite a key as a method` | same | cpu 1.009 [1.006, 1.012] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.974 [0.970, 0.977] |
| `Mash#deep_merge: a nested update` | same | cpu 0.993 [0.990, 0.996] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.957 [0.954, 0.961] |

Across the board:

- cpu 1.005 [1.003, 1.007] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🔻 Duel: 4 benchmarks failed

Compared 37681bd (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

| Benchmark | Failure | Most extra CPU in |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | cpu +44.9% | `Hashie::Mash#key?` +20.1% |
| `KeepOriginalKeys: read Symbol keys as methods` | cpu +45.0% | `Hashie::Mash#key?` +18.9% |
| `KeepOriginalKeys: read String keys as methods` | cpu +57.6% | `Hashie::Mash#key?` +18.2% |
| `Mash: read keys as methods` | cpu +49.6% | `Hashie::Mash#key?` +22.3% |

<details>
<summary>Details: 27 benchmarks in 205s</summary>

**`Mash: read keys given as Symbols as methods`**: worse cpu in every measurement

```text
cpu: 1.178µs → 1.706µs an iteration (1.45x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +20.1%  +31.2%  Hashie::Mash#key?
    +8.5%   +8.5%  Hash#key?
    +6.1%  +36.0%  block in <top (required)>
    +3.1%   +3.1%  Hashie::Mash#convert_key
    +1.3%  +31.2%  Hashie::Mash#method_missing
    +1.3%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read Symbol keys as methods`**: worse cpu in every measurement

```text
cpu: 1.438µs → 2.086µs an iteration (1.45x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +18.9%  +32.0%  Hashie::Mash#key?
    +8.6%   +8.6%  Hash#key?
    +5.6%  +38.5%  Hashie::Mash#method_missing
    +3.6%  +10.7%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +0.9%  +33.1%  Duel::Harness#iterate
    +0.9%   +0.9%  Hashie::Mash#custom_reader
    +0.9%   +0.9%  Hash#[]
    +2.1%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read String keys as methods`**: worse cpu in every measurement

```text
cpu: 2.252µs → 3.549µs an iteration (1.58x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +18.2%  +41.1%  Hashie::Mash#key?
   +12.3%  +12.3%  Hash#key?
   +11.3%  +11.3%  Hashie::Extensions::Mash::KeepOriginalKeys#_convert
    +3.3%  +21.2%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +2.0%  +46.4%  Hashie::Mash#method_missing
    +1.0%  +44.7%  Duel::Harness#iterate
    +0.3%  +43.7%  Method#call
    +0.3%   +0.3%  Duel::Harness#once
    -0.7%          in garbage collection, apart from the code
```

**`Mash: read keys as methods`**: worse cpu in every measurement

```text
cpu: 1.338µs → 1.994µs an iteration (1.50x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +22.3%  +48.6%  Hashie::Mash#key?
   +15.8%  +16.4%  Hashie::Mash#convert_key
   +10.7%  +10.7%  Hash#key?
    +1.8%  +48.4%  Hashie::Mash#method_missing
    +1.3%   +1.5%  Duel::Context#once
    +0.6%   +0.6%  Kernel#is_a?
    +0.6%   +0.6%  Hash#default_proc
    +0.2%   +0.2%  Duel::Harness#once
    +1.1%          in garbage collection, apart from the code
```

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | **regressed** | cpu 1.449 [1.441, 1.457] slower |
| `KeepOriginalKeys: read Symbol keys as methods` | **regressed** | cpu 1.450 [1.429, 1.472] slower |
| `KeepOriginalKeys: read String keys as methods` | **regressed** | cpu 1.576 [1.554, 1.601] slower |
| `Mash: read keys as methods` | **regressed** | cpu 1.496 [1.480, 1.512] slower |
| `Dash.new: required properties and defaults` | same | cpu 1.005 [0.999, 1.010] |
| `Dash: read and write properties` | same | cpu 0.992 [0.982, 1.002] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.001 [0.991, 1.010] |
| `Dash.new: coerced properties` | same | cpu 1.001 [0.995, 1.006] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.995 [0.985, 1.005] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.003 [0.997, 1.009] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.998, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 1.003 [0.995, 1.012] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.996 [0.986, 1.005] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 0.990 [0.984, 1.000] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.999 [0.988, 1.009] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.997 [0.994, 1.001] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.012 [1.005, 1.018] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.988 [0.979, 0.997] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.000 [0.991, 1.009] |
| `Mash.new: a nested JSON response` | same | cpu 1.005 [0.998, 1.011] |
| `Mash: read keys with suffixes` | same | cpu 1.042 [1.037, 1.046] |
| `Mash: read keys with [] and dig` | same | cpu 1.003 [0.997, 1.009] |
| `Mash: write new keys as methods` | same | cpu 1.002 [0.996, 1.008] |
| `Mash: overwrite a key as a method` | same | cpu 1.001 [0.996, 1.005] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.983 [0.977, 0.990] |
| `Mash#deep_merge: a nested update` | same | cpu 1.004 [0.998, 1.010] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.000 [0.992, 1.019] |

Across the board:

- cpu 1.004 [1.001, 1.006] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

