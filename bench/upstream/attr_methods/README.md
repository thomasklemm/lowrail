# AMD1: cheaper `define_attribute_methods` per worker (2026-11-30) — dropped

Lead 4 of the [boot and memory round](../../../docs/upstream/rails-boot-memory-2026-11-30.md): Active Record defines
attribute methods lazily in every worker after fork. Defining them lazily is deliberate (boot must not need the
database), so the bet was to make `define_attribute_methods` itself cheaper and stay exact. Queue item
[AMD1](../pr-queue/items/AMD1.md).

**Result: dropped.** The best exact change found in the shared path cuts the definition itself by about 12% CPU
and 16% of its objects. Per worker after fork, though, the first request and the first cycle don't move outside
their A/A in any of the four apps measured. Attribute methods are 7–10% of a worker's first cycle (0–19% of its
first request), so a 12% cut of them is about 1% of a worker's first cycle, below what a worker cohort on this orb
resolves. No PR, no reviews, nothing posted.

## Setup

* **Orb:** a1.large (8 vCPUs, 4 cores × 2 threads), Intel(R) Xeon(R) Processor @ 2.60GHz, as Thomas asked for this
  round. Every timed run was pinned to core 3, serially, with nothing else running.
* **Rails:** main `8b77cc819b` (base) and the candidate `e97b531a7c` on top of it
  ([candidate.patch](candidate.patch), local only, never pushed).
* **Rubies:** 4.0.10 (`a704b7cd95`, the pin) for the interpreter and YJIT; master `0d399335b7` built
  `--enable-zjit --enable-yjit` for the interpreter, ZJIT and YJIT. Each comparison stays within one Ruby.
* **Apps:** census copies (`script/census setup --corpus censusbm --ruby 4.0.10 --ruby-overlays
  fixtures/corpus/frontier-master`) of Casa, Hackatime, Writebook and Pingcrm, the apps with the largest attribute
  method cost in the boot round. Codetriage's setup failed (`db:create` over TCP asked for a PostgreSQL password),
  so it is missing.

## Where the per-attribute cost goes (Rails main)

[micro.rb](micro.rb): 400 fresh models on one 18-column table, schema loaded, then each model's
`define_attribute_methods`; GC off in the window. 21 attribute method patterns, so 21 methods per attribute.

* 4.0.10, interpreter: **98 µs CPU and 116 objects per attribute**. Master: interpreter 98 µs, ZJIT 92 µs, YJIT
  108 µs ([micro/table.md](data/micro/table.md)). ZJIT barely helps: the work is method-table writes and checks
  run once each.
* Objects ([micro.rb](micro.rb) with `TRACE=1`), per attribute: `AttributeMethodPattern#method_name`'s `String#%`
  21.0, `MethodSet#apply`'s `instance_method` (one `UnboundMethod` per defined method) 20.7, the namespace Symbol
  that `define_proxy_call` interpolates per call 18.7, `define_proxy_call`'s `*call_args` Array 18.7.
* CPU, stackprof ([profile-4.0.10-main.txt](data/profile-4.0.10-main.txt)), shares of the window:
  `Module#define_method` 20% (unavoidable), `String#%` 8%, `define_proxy_call` itself 8%,
  `MethodSet#define_cached_method` 7%, the mangled-name `Regexp#match?` 7%, `Module#method_defined?` 5%,
  `instance_method_already_implemented?` with the dangerous-name `Set` lookup 9%, and
  `respond_to?(define_method_…, true)` per pattern and attribute 5% (through `DynamicMatchers#respond_to_missing?`).
  The mutex is not visible (one uncontended `Monitor#synchronize` per model). Attribute name normalization is the
  mangled-name regexp and two `to_sym` per method, about 9% together.
* In a real app the GC adds to that: in Casa's all-models window GC marking is 37% of the samples
  ([profile-casa-all-main.txt](data/profile-casa-all-main.txt)), so objects matter there.
* `module_eval` is 6% of Casa's window: the code generator shares one compiled method per name and pattern across
  models, so a worker compiles only names no other model compiled before.

## The candidate

[candidate.patch](candidate.patch), `activemodel/lib/active_model/attribute_methods.rb`, 6 lines added, 10 removed:

* `AttributeMethodPattern#method_name` interpolates `"#{@prefix}#{attr_name}#{@suffix}"` instead of
  `@method_name % attr_name` (no format parsing).
* Each pattern builds its proxy namespace Symbol once, `@proxy_namespace = :"active_model_proxy_#{@proxy_target}"`,
  next to the `define_method_*` Symbol it already keeps; `define_proxy_call` gets it instead of interpolating
  `:"#{namespace}_#{proxy_target}"` for every attribute and pattern. `define_proxy_call` has no other caller in
  Rails, and a GitHub code search found none outside copies of Rails.

Shape: L0, no new names beyond one reader, one moved comment.

### Exactness

[probe.rb](probe.rb), run once on each tree on 4.0.10, outputs in [data/probe](data/probe) (`diff.txt` is the raw
diff, which also lists object addresses):

* **Identical** for all 1,060 generated methods (name, visibility, owner, arity, parameters, source location,
  original name) and the result of calling every no-argument method, on: plain columns, `alias_attribute` on the
  model and on an abstract parent, an enum with prefix, `store` and `store_accessor`, a custom type, a virtual
  attribute, columns named `my col(omg)`, `with space`, `ends?`, `bang!`, `名前`, `Capital`, `_under`, `id_value`,
  `title_was` next to `title`, a user override of `name_changed?`, an STI subclass with its own alias and an
  override, a keyless table, a string primary key, ActiveModel::Attributes with Dirty and an alias, and a plain
  ActiveModel::AttributeMethods class with prefix, suffix, affix, parameters and a non-ASCII prefix. A column named
  `save` raises the same `DangerousAttributeError`. The method caches hold the same namespaces and methods.
* **Different** (found by the probe), only for names or affixes outside UTF-8: `String#%` and interpolation pick the
  result encoding differently. A UTF-16LE name passed to the plain pattern returns a UTF-16LE string on main and
  raises `Encoding::CompatibilityError` on the candidate; a pattern built from a US-ASCII prefix and a binary suffix
  gives UTF-8 names on main and ASCII-8BIT ones on the candidate (ASCII-only, so the same Symbols). Column names and
  string literals don't reach this, but a revival would have to keep `%` or start the interpolation from a UTF-8
  literal and probe again.
* Checklist items 1–8 were not run separately: the change touches no user object except the attribute name
  (`to_s` through `%s` vs interpolation, both `rb_obj_as_string`, probed with Symbols, Integers, `nil`, custom and
  non-String `to_s`). No Rails test suite was run.

## Measurements

### Micro, CPU per attribute (10 rounds, main / candidate / main per round, A/A)

[micro_cohort.sh](micro_cohort.sh), [micro_report.rb](micro_report.rb), [data/micro](data/micro):

| Ruby | Mode | base µs/attr | candidate − base [95%] | A/A [95%] | objects/attr |
| --- | --- | ---: | ---: | ---: | --- |
| 4.0.10 | no JIT | 98.1 | −11.8% [−14.4, −8.6 µs] | −0.4% [−2.6, +2.0 µs] | 116.2 → 97.4 |
| master | no JIT | 98.4 | −9.3% [−13.2, −5.8 µs] | +6.3% [+0.5, +12.2 µs], A/A fails: no claim | 116.1 → 97.4 |
| master | ZJIT | 92.2 | −11.7% [−17.4, −4.4 µs] | −2.1% [−7.6, +2.7 µs] | 116.1 → 97.3 |
| master | YJIT | 107.6 | −11.9% [−18.8, −8.1 µs] | −1.6% [−8.0, +4.4 µs] | 116.6 → 97.9 |

### Micro, Callgrind and objects (`script/upstream-bench`)

[body/cg-4.0.10](body/cg-4.0.10), script [attr_body.rb](attr_body.rb): one call defines a new 10-column model's
attribute methods (class creation included), N = 200. The Callgrind dumps are packed in
`callgrind-dumps.tar.xz` there; the rest of `raw/` is as the tool wrote it.

* 4.0.10, no JIT: 9,898,840 → 9,301,742 Ir per model (**−6.0%**, A/A 0.02%), 1,717 → 1,532 objects.
* 4.0.10, YJIT: −5.0% Ir, but not JIT-flat (every new class compiles and invalidates), no claim; 1,719 → 1,534
  objects.

### Per worker after fork (4.0.10, no JIT)

[attrfork.rb](attrfork.rb), [run.rb](run.rb), [report.rb](report.rb), [data/i4](data/i4) (full table in
[table.md](data/i4/table.md)). Each app boots in production with `eager_load` as a Puma master with
`preload_app!` would, then forks 4 workers one after another; each times its first `GET /`, its first census cycle
(building the workloads and running them once) and a warm second cycle, and the CPU inside the outermost
`define_attribute_methods` calls. A last fork defines every model's attribute methods ("all"). 6 rounds of base,
candidate, base again, each a fresh boot: 24 workers and 6 all-models forks per arm.

| App | first request CPU, base | its attribute methods | first cycle CPU, base | its attribute methods | candidate − base, first cycle CPU | A/A | all models, base | candidate − base | A/A |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| casa | 94.7 ms | 17.7 ms | 913 ms | 78.5 ms | −1.9% [−50, +15 ms] | +0.1% | 178 ms | **−8.2%** [−23, −6.5 ms] | +3.0% |
| hackatime | 74.3 ms | 0 | 551 ms | 47.0 ms | −0.4% [−26, +23 ms] | −0.1% | 138 ms | −0.4% | −0.3% |
| writebook | 46.2 ms | 4.0 ms | 373 ms | 25.6 ms | −4.3% [−34, +1.2 ms] | −2.8% | 31.5 ms | −8.5% (inside A/A) | −5.0% |
| pingcrm | 15.6 ms | 0 | 146 ms | 15.1 ms | −6.6% [−18, −0.2 ms]\* | −0.4% | 24.1 ms | **−16.5%** [−6.0, −2.2 ms] | −6.0% |

* The first request and the warm cycle move outside their A/A in no app; wall time follows CPU (I/O to
  PostgreSQL adds 0–20 ms).
* \* Pingcrm's first-cycle interval barely excludes 0, but its 9.7 ms is six times the 1.6 ms the candidate saved
  inside `define_attribute_methods` in the same workers, so it is noise, not the change.
* Inside the attribute method window the candidate saves 1.6–5.9 ms per worker in the first cycle (−7 to −10%) in
  Casa, Writebook and Pingcrm and nothing in Hackatime (+0.8 ms, inside its A/A), and 8–10% of the all-models
  objects in every app, deterministically (Casa −13,062 objects for all 79 models). Hackatime's
  all-models CPU doesn't move although its objects drop 8.2%.

### ZJIT per worker

Not run: this orb has no master bundles of the apps, and the micro shows the candidate's share is the same under
ZJIT (−11.7%) as without a JIT. With attribute methods at most about 10% of a worker's first cycle, the expected
per-worker effect under ZJIT is about 1% as well.

## Why it is dropped

* The bar was a measurable first-request or first-cycle effect per worker; none came out of the A/A, and the
  arithmetic says none can at this size: 12% of 7–10% is about 1%.
* Even removing all attribute method definition would save 7–10% of a worker's first cycle and up to 19% of a first
  request (Casa), once per worker. The exact cuts left in the shared path (the `respond_to?` per pattern and
  attribute, the mangled-name regexp, the `*call_args` Array, caching `UnboundMethod`s at a memory cost) are each
  about 5–8% of the definition, so no combination reaches a worker-level effect either.
* The encoding difference would need one more probe round for a change nobody would notice per worker.

What would revive it: a design that defines fewer methods per attribute (21 per attribute today, most of them
Dirty's), which is a Rails design question, not an exact performance change; or an app where attribute methods
are a much larger share of a worker's first requests.

## Overlap check (2026-11-30)

`gh search prs --repo rails/rails` for `define_attribute_methods`, `attribute methods allocations`,
`CodeGenerator`, `define_proxy_call`, `define_cached_method`, `attribute_method_patterns`,
`generated attribute methods`, `attribute methods fork`, `instance_method_already_implemented`,
`dangerous_attribute_method`, `attribute method(s)`, `MethodSet`, `memory ⬇️`, `AttributeMethodPattern`,
`alias_attribute` (created since 2025-01 or updated since 2026-08), and `git log` of the touched files since
2025-06. Nothing open touches the definition path. Related and merged: hmcguire-shopify's
rails/rails#58905 (lazy `call_args` inspection, the same function, 2026-09) and #58462; fuzzyrichie's
#59900/#59901 (CodeGenerator for class_attribute and relation delegation); tenderlove's slot readers (#59141).
Open but elsewhere in the file: #57863 (gramos, `alias_attribute` precedence), #58380 (kamipo, store attributes).
