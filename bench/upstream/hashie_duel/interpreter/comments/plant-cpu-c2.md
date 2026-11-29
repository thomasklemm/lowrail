<!-- duel status=failed -->
## Interpreter

### 🔻 Duel: 5 benchmarks failed

Compared 37681bd (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

| Benchmark | Failure | Most extra CPU in |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | cpu +49.9% | `Hashie::Mash#convert_key` +9.7% |
| `KeepOriginalKeys: read Symbol keys as methods` | cpu +47.2% | `Hashie::Extensions::Mash::KeepOriginalKeys#convert_key` +12.5% |
| `KeepOriginalKeys: read String keys as methods` | cpu +59.6% | `Hashie::Mash#key?` +16.2% |
| `Mash: read keys as methods` | cpu +51.1% | `Hashie::Mash#key?` +13.8% |
| `Mash: read keys with suffixes` | cpu +6.2% | `Hashie::Mash#method_missing` +3.0% |

<details>
<summary>Details: 27 benchmarks in 250s</summary>

**`Mash: read keys given as Symbols as methods`**: worse cpu in every measurement

```text
cpu: 2.515µs → 3.76µs an iteration (1.50x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
    +9.7%  +10.9%  Hashie::Mash#convert_key
    +9.1%  +29.9%  Hashie::Mash#key?
    +8.8%   +8.8%  Hash#key?
    +7.6%  +39.2%  Hashie::Mash#method_missing
    +2.7%   +2.7%  Kernel#block_given?
    +1.3%   +1.3%  Kernel#is_a?
    +0.6%  +40.0%  block in <top (required)>
    +0.4%  +40.8%  Duel::Harness#iterate
    +1.5%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read Symbol keys as methods`**: worse cpu in every measurement

```text
cpu: 2.088µs → 3.08µs an iteration (1.47x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +12.5%  +13.3%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
   +11.7%  +42.4%  Hashie::Mash#method_missing
   +11.1%  +28.1%  Hashie::Mash#key?
    +4.1%   +4.1%  Hash#key?
    +3.5%   +2.7%  Hashie::Mash#custom_reader
    +0.2%   +0.2%  Hash#[]
    +1.6%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read String keys as methods`**: worse cpu in every measurement

```text
cpu: 3.526µs → 5.621µs an iteration (1.60x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +16.2%  +47.4%  Hashie::Mash#key?
   +12.9%  +24.8%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +8.8%  +49.6%  Hashie::Mash#method_missing
    +8.3%   +9.2%  Hashie::Extensions::Mash::KeepOriginalKeys#_convert
    +5.9%   +5.9%  Hash#key?
    +2.6%  +51.8%  block in <top (required)>
    +1.1%   +1.1%  Kernel#block_given?
    +0.9%   +0.9%  Module#===
    +3.1%          in garbage collection, apart from the code
```

**`Mash: read keys as methods`**: worse cpu in every measurement

```text
cpu: 2.769µs → 4.166µs an iteration (1.51x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +13.8%  +32.4%  Hashie::Mash#key?
   +11.3%  +11.1%  Hashie::Mash#convert_key
    +8.7%   +8.7%  Hash#key?
    +7.6%  +39.8%  Hashie::Mash#method_missing
    +1.2%   +1.2%  Hash#[]
    +0.4%  +37.7%  Method#call
    +0.4%   +0.4%  Kernel#block_given?
    +3.9%          in garbage collection, apart from the code
```

**`Mash: read keys with suffixes`**: worse cpu in every measurement

```text
cpu: 4.534µs → 4.808µs an iteration (1.06x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
    +3.0%   +2.4%  Hashie::Mash#method_missing
    +2.9%   +2.9%  Hash#key?
    +1.2%   +1.8%  Hashie::Mash#convert_key
    +1.1%   +2.0%  Duel::Context#once
    +0.9%   +5.3%  Hashie::Mash#key?
    +0.9%   -1.8%  Hashie::Mash#custom_reader
    +0.9%   +0.9%  Kernel#respond_to?
    +0.9%   +0.9%  Duel::Harness#once
    +3.0%          in garbage collection, apart from the code
```

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | **regressed** | cpu 1.499 [1.489, 1.514] slower |
| `KeepOriginalKeys: read Symbol keys as methods` | **regressed** | cpu 1.472 [1.453, 1.490] slower |
| `KeepOriginalKeys: read String keys as methods` | **regressed** | cpu 1.596 [1.585, 1.610] slower |
| `Mash: read keys as methods` | **regressed** | cpu 1.511 [1.498, 1.523] slower |
| `Mash: read keys with suffixes` | **regressed** | cpu 1.062 [1.056, 1.069] slower |
| `Dash.new: required properties and defaults` | same | cpu 1.004 [0.999, 1.011] |
| `Dash: read and write properties` | same | cpu 1.005 [0.991, 1.022] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.003 [0.993, 1.012] |
| `Dash.new: coerced properties` | same | cpu 1.001 [0.993, 1.011] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 1.001 [0.994, 1.010] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.001 [0.994, 1.007] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.001 [0.998, 1.004] |
| `Mash.new: a flat Hash` | same | cpu 1.004 [0.995, 1.015] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.004 [0.996, 1.014] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.001 [0.995, 1.007] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.001 [0.996, 1.006] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 1.001 [0.998, 1.006] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.003 [0.997, 1.010] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.008 [1.000, 1.018] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.999 [0.994, 1.005] |
| `Mash.new: a nested JSON response` | same | cpu 1.004 [0.995, 1.013] |
| `Mash: read keys with [] and dig` | same | cpu 0.999 [0.994, 1.005] |
| `Mash: write new keys as methods` | same | cpu 1.004 [0.996, 1.013] |
| `Mash: overwrite a key as a method` | same | cpu 1.003 [0.999, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.002 [0.996, 1.008] |
| `Mash#deep_merge: a nested update` | same | cpu 1.003 [0.996, 1.012] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.005 [0.993, 1.018] |

Across the board:

- cpu 1.007 [1.003, 1.012] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## YJIT

### 🔻 Duel: 4 benchmarks failed

Compared 37681bd (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

| Benchmark | Failure | Most extra CPU in |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | cpu +41.6% | `Hash#key?` +19.1% |
| `KeepOriginalKeys: read Symbol keys as methods` | cpu +35.6% | `Hash#key?` +15.3% |
| `KeepOriginalKeys: read String keys as methods` | cpu +55.9% | `Hash#key?` +25.5% |
| `Mash: read keys as methods` | cpu +52.7% | `Hash#key?` +27.0% |

<details>
<summary>Details: 27 benchmarks in 199s, 1 unsettled</summary>

**`Mash: read keys given as Symbols as methods`**: worse cpu in every measurement

```text
cpu: 678.7ns → 960ns an iteration (1.42x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +19.1%  +19.1%  Hash#key?
   +10.4%  +10.4%  Hashie::Mash#convert_key
    +2.9%  +30.5%  Hashie::Mash#key?
    +2.3%  +32.2%  Hashie::Mash#method_missing
    +1.7%  +34.7%  block in <top (required)>
    +0.8%   +0.8%  Duel::Context#once
    +1.4%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read Symbol keys as methods`**: worse cpu in every measurement

```text
cpu: 628.8ns → 864.6ns an iteration (1.36x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +15.3%  +15.3%  Hash#key?
    +5.1%  +21.6%  Hashie::Mash#method_missing
    +5.1%  +20.7%  Hashie::Mash#key?
    +0.5%  +19.8%  Method#call
    +0.2%   -4.2%  Hashie::Mash#custom_reader
    +0.7%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read String keys as methods`**: worse cpu in every measurement

```text
cpu: 1.037µs → 1.614µs an iteration (1.56x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +25.5%  +25.5%  Hash#key?
    +8.2%   +8.2%  Hashie::Extensions::Mash::KeepOriginalKeys#_convert
    +3.9%  +29.8%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +3.6%  +39.9%  Hashie::Mash#key?
    +2.4%  +44.4%  block in <top (required)>
    +1.9%  +42.1%  Hashie::Mash#method_missing
    +0.4%  +43.1%  Duel::Harness#iterate
    -1.1%          in garbage collection, apart from the code
```

**`Mash: read keys as methods`**: worse cpu in every measurement

```text
cpu: 831.2ns → 1.265µs an iteration (1.53x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +27.0%  +27.0%  Hash#key?
    +5.3%  +43.5%  block in <top (required)>
    +4.5%   +4.5%  Hashie::Mash#convert_key
    +3.9%  +37.6%  Hashie::Mash#key?
    +3.5%  +38.4%  Hashie::Mash#method_missing
    +0.6%   +0.6%  Hash#default_proc
    +0.2%   -2.6%  Hashie::Mash#custom_reader
    +2.0%          in garbage collection, apart from the code
```

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | **regressed** | cpu 1.416 [1.406, 1.425] slower |
| `KeepOriginalKeys: read Symbol keys as methods` | **regressed** | cpu 1.356 [1.337, 1.379] slower |
| `KeepOriginalKeys: read String keys as methods` | **regressed** | cpu 1.559 [1.544, 1.579] slower |
| `Mash: read keys as methods` | **regressed** | cpu 1.527 [1.515, 1.539] slower |
| `Mash: read keys with suffixes` | unsettled | cpu 1.049 [1.045, 1.052] unsettled |
| `Dash.new: required properties and defaults` | same | cpu 0.998 [0.992, 1.005] |
| `Dash: read and write properties` | same | cpu 1.008 [1.002, 1.024] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.003 [0.997, 1.009] |
| `Dash.new: coerced properties` | same | cpu 1.001 [0.996, 1.005] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.994 [0.989, 0.999] |
| `Dash.new: coerced nested Dashes` | same | cpu 0.993 [0.989, 0.997] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 1.000 [0.997, 1.003] |
| `Mash.new: a flat Hash` | same | cpu 0.995 [0.993, 0.998] |
| `PermissiveRespondTo: Mash.new` | same | cpu 0.994 [0.992, 0.996] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.000 [0.997, 1.003] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 0.995 [0.993, 0.998] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.998 [0.995, 1.001] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.002 [0.997, 1.007] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 1.002 [0.996, 1.007] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 0.999 [0.995, 1.004] |
| `Mash.new: a nested JSON response` | same | cpu 1.000 [0.996, 1.005] |
| `Mash: read keys with [] and dig` | same | cpu 0.998 [0.993, 1.003] |
| `Mash: write new keys as methods` | same | cpu 1.010 [1.008, 1.013] |
| `Mash: overwrite a key as a method` | same | cpu 1.004 [0.998, 1.009] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 1.009 [1.003, 1.015] |
| `Mash#deep_merge: a nested update` | same | cpu 1.002 [0.998, 1.006] |
| `Mash#to_hash: a nested Mash` | same | cpu 0.989 [0.982, 0.995] |

An unsettled timing was too close to the limit to settle. It doesn't fail the run, but one that's unsettled in run after run is noisy.

Across the board:

- cpu 1.003 [1.001, 1.005] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

## ZJIT

### 🔻 Duel: 4 benchmarks failed

Compared 37681bd (merged with `ctest/di-base`) with cb6d060 (where HEAD left `origin/ctest/di-base`).

| Benchmark | Failure | Most extra CPU in |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | cpu +45.3% | `Hashie::Mash#key?` +14.2% |
| `KeepOriginalKeys: read Symbol keys as methods` | cpu +48.7% | `Hashie::Mash#key?` +23.5% |
| `KeepOriginalKeys: read String keys as methods` | cpu +60.0% | `Hash#key?` +15.0% |
| `Mash: read keys as methods` | cpu +49.5% | `Hashie::Mash#key?` +19.2% |

<details>
<summary>Details: 27 benchmarks in 204s</summary>

**`Mash: read keys given as Symbols as methods`**: worse cpu in every measurement

```text
cpu: 1.176µs → 1.704µs an iteration (1.45x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +14.2%  +32.8%  Hashie::Mash#key?
   +12.0%  +12.0%  Hash#key?
    +7.1%   +7.1%  Hashie::Mash#convert_key
    +1.9%  +33.7%  block in <top (required)>
    +0.9%   +1.5%  Duel::Context#once
    +0.6%   +0.6%  Duel::Harness#once
    +0.4%  +34.5%  Duel::Harness#iterate
    +0.4%  +34.1%  Method#call
    -0.4%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read Symbol keys as methods`**: worse cpu in every measurement

```text
cpu: 1.403µs → 2.081µs an iteration (1.49x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +23.5%  +33.6%  Hashie::Mash#key?
    +9.8%   +9.8%  Hash#key?
    +3.3%  +36.9%  Hashie::Mash#method_missing
    +1.5%   +1.5%  Duel::Context#once
    +1.2%  +39.6%  block in <top (required)>
    +0.9%   +7.7%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +0.9%   +0.9%  Hash#default_proc
    +0.6%   +0.6%  Hash#[]
    -1.8%          in garbage collection, apart from the code
```

**`KeepOriginalKeys: read String keys as methods`**: worse cpu in every measurement

```text
cpu: 2.21µs → 3.539µs an iteration (1.60x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +15.0%  +15.0%  Hash#key?
   +11.8%  +41.5%  Hashie::Mash#key?
    +9.3%   +9.3%  Hashie::Extensions::Mash::KeepOriginalKeys#_convert
    +3.8%  +42.8%  Hashie::Mash#method_missing
    +3.8%  +20.8%  Hashie::Extensions::Mash::KeepOriginalKeys#convert_key
    +1.9%  +42.8%  Method#call
    +1.0%   +1.0%  Duel::Context#once
    +3.8%          in garbage collection, apart from the code
```

**`Mash: read keys as methods`**: worse cpu in every measurement

```text
cpu: 1.339µs → 1.988µs an iteration (1.50x)
where the extra CPU went (as a share of the baseline's: in each frame itself, and with what it called):
   +19.2%  +48.2%  Hashie::Mash#key?
   +13.6%  +13.6%  Hash#key?
   +11.2%  +13.2%  Hashie::Mash#convert_key
    +6.4%  +55.1%  Hashie::Mash#method_missing
    +3.7%   +3.7%  Hash#[]
    +2.0%   +2.0%  Kernel#is_a?
    +0.9%  +51.5%  Method#call
    +0.7%  +52.2%  Duel::Harness#iterate
    +0.4%          in garbage collection, apart from the code
```

| Benchmark | Verdict | Timings (ratio [interval]) |
|---|---|---|
| `Mash: read keys given as Symbols as methods` | **regressed** | cpu 1.453 [1.445, 1.462] slower |
| `KeepOriginalKeys: read Symbol keys as methods` | **regressed** | cpu 1.487 [1.462, 1.511] slower |
| `KeepOriginalKeys: read String keys as methods` | **regressed** | cpu 1.600 [1.581, 1.621] slower |
| `Mash: read keys as methods` | **regressed** | cpu 1.495 [1.479, 1.508] slower |
| `Dash.new: required properties and defaults` | same | cpu 1.007 [1.002, 1.012] |
| `Dash: read and write properties` | same | cpu 0.995 [0.989, 1.002] |
| `Trash.new: renamed and transformed properties` | same | cpu 1.005 [0.997, 1.013] |
| `Dash.new: coerced properties` | same | cpu 1.003 [0.997, 1.009] |
| `Dash.new: String keys with IndifferentAccess` | same | cpu 0.999 [0.990, 1.008] |
| `Dash.new: coerced nested Dashes` | same | cpu 1.000 [0.992, 1.008] |
| `PermissiveRespondTo: include in a Mash subclass` | same | cpu 0.998 [0.995, 1.001] |
| `Mash.new: a flat Hash` | same | cpu 1.003 [0.995, 1.010] |
| `PermissiveRespondTo: Mash.new` | same | cpu 1.004 [0.992, 1.013] |
| `PermissiveRespondTo: write a new key as a method` | same | cpu 1.009 [0.996, 1.023] |
| `PermissiveRespondTo: overwrite a key as a method` | same | cpu 1.000 [0.989, 1.007] |
| `IndifferentAccess: new from a nested JSON response` | same | cpu 0.996 [0.993, 0.998] |
| `IndifferentAccess: read String and Symbol keys` | same | cpu 1.018 [1.009, 1.025] |
| `IndifferentAccess: write String and Symbol keys` | same | cpu 0.991 [0.982, 1.004] |
| `DeepFind and DeepFetch: nested keys` | same | cpu 1.003 [0.996, 1.010] |
| `Mash.new: a nested JSON response` | same | cpu 1.002 [0.996, 1.011] |
| `Mash: read keys with suffixes` | same | cpu 1.043 [1.040, 1.046] |
| `Mash: read keys with [] and dig` | same | cpu 1.002 [0.996, 1.008] |
| `Mash: write new keys as methods` | same | cpu 1.004 [0.999, 1.010] |
| `Mash: overwrite a key as a method` | same | cpu 1.002 [0.998, 1.005] |
| `Mash: respond_to? a key, a suffix and a missing name` | same | cpu 0.980 [0.976, 0.986] |
| `Mash#deep_merge: a nested update` | same | cpu 1.000 [0.995, 1.005] |
| `Mash#to_hash: a nested Mash` | same | cpu 1.000 [0.991, 1.009] |

Across the board:

- cpu 1.006 [1.003, 1.010] same (limit 1.0125, 27 benchmarks)

A timing is slower when a 99.0% confidence interval for its ratio, the candidate's to the baseline's, is above 1.02. [How Duel decides](https://github.com/sferik/duel-ruby/blob/main/docs/how-it-works.md#how-duel-tells-a-regression-from-noise)

</details>

