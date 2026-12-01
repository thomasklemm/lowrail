# Whole-request Callgrind: master against the protected-call prototypes

Record-quality Ir, not timing. Census 14z's cg lane method ([census14z/lane.sh](../../census14z/lane.sh) `cg`, here
[lane.sh](../lane.sh) with an `ORDER` override for subsets): one round per Ruby, two fresh processes per mode (twins
a and b; the twins of one Ruby are its A/A), 60 warmup cycles plus 15 warm windows of 2 cycles (interpreter: 90
warmup cycles), one measured window (cycles 91–92 in every mode), Ir per operation of the measured window minus the
empty window. "Steady" leaves out the compile, profiling and invalidation entry points (census 14z's measure). Every
process starts from setup's database (`census14z/db.sh restore`), `RUBY_GC_HEAP_INIT_BYTES=32 MiB`, ZJIT with
`--zjit-exec-mem-size=512 --zjit-mem-size=1024`. Pinned Valgrind 3.19 with 512 MiB brk (`script/bench-valgrind`).

* Rubies on ruby/ruby `fb69fe293b`: master (base), proto, proto2; h9 = k0kubun/ruby `zjit-headline9` `e87bbd8780`, a
  different tree (master plus the headline commits), ZJIT only, to show what remains once ZJIT compiles the sends.
* Apps: census 14z's seven on Rails main `439aad5ac9` (the count's copies; [setup.sh](../setup.sh)). An operation is one
  request (the window's 2 cycles × the app's workloads), so a cell is the mean over the app's workload mix, not one
  workload.
* Driver: [pipeline.sh](../pipeline.sh) (count, then master I Y Z Z Y I, proto I Y Z Z Y I, h9 Z Z),
  [pipeline2.sh](../pipeline2.sh) (proto2 I Z Z I); all seven apps in parallel, one lane per app.
  Tables: [cg_compare.rb](../cg_compare.rb); per-function differences: [fn_diff.rb](../fn_diff.rb).
* Raw dumps and logs: [cg.tar.xz](cg.tar.xz) (master, proto, h9); proto2 v1 (partial) and v2:
  [superseded-proto2-v1-v2-cg.tar.xz](superseded-proto2-v1-v2-cg.tar.xz).

**The table here has proto2 v2 (`4876416b0e`), superseded**; master, proto and h9 cells stand. proto2 v3
(`a3a8cd32b5`) cells follow in a later commit.

## Results (steady Ir per operation, M Ir)

[cg-table-with-proto2-v2.md](cg-table-with-proto2-v2.md) has all six tables (interpreter, ZJIT, YJIT; with and without
glibc allocator internals). The proto/master ratios:

| app | interp proto/master (A/A master, proto) | ZJIT proto/master (A/A) | YJIT proto/master (A/A) | h9 ZJIT/master ZJIT (A/A h9) |
| --- | --- | --- | --- | --- |
| blog | −0.63% (2.39%, 2.05%) | −0.50% (1.01%, 3.31%) | +0.12% (1.23%, 0.05%) | −13.58% (0.25%) |
| casa | +0.04% (0.00%, 0.02%) | −0.14% (0.01%, 0.05%) | −0.01% (0.03%, 0.03%) | gap (below) |
| hackatime | +0.18% (0.08%, 0.05%) | −0.05% (0.15%, 0.10%) | −0.28% (0.50%, 0.12%) | −15.59% (0.41%) |
| pingcrm | +0.99% (0.01%, 0.05%) | −0.19% (0.02%, 0.24%) | +0.53% (0.28%, 0.68%) | −16.37% (0.53%) |
| react-starter-kit | −1.87% (4.18%, 0.24%) | −0.24% (0.66%, 0.62%) | +0.34% (0.28%, 0.15%) | −11.24% (0.79%) |
| redprints-cfp | +0.25% (0.39%, 0.07%) | −0.19% (1.18%, 0.91%) | −0.04% (0.10%, 0.31%) | −11.71% (2.64%) |
| writebook | −0.00% (0.01%, 0.01%) | −0.35% (0.04%, 0.03%) | +0.01% (0.03%, 0.18%) | −16.74% (0.05%) |

Without glibc's allocator internals (`malloc_consolidate`, `unlink_chunk`, `_int_malloc` and friends, self Ir in
libc), interpreter proto/master: blog −0.15%, casa +0.04%, hackatime +0.24%, pingcrm −0.02%, react-starter-kit +0.11%,
redprints-cfp +0.02%, writebook −0.03%; ZJIT: −1.03%, −0.11%, −0.09%, −0.21%, −0.11%, −0.19%, −0.38%.

* **The prototype moves whole requests by less than 0.4% in the interpreter and under ZJIT** once the allocator noise
  is out. That matches the count: at 43–398 protected sends per request (mean over workloads) and about 250 Ir saved per
  send, the expected saving is 11–100 k Ir per request, 0.05–0.18% of the interpreted requests (7–142 M Ir) and
  0.09–0.27% under ZJIT (4.6–98 M Ir).
* **PingCRM interpreter +0.99%** is glibc's `malloc_consolidate` and `unlink_chunk` (+80 k and +37 k Ir/op in twin a):
  the twins of one build move by the same order (master a vs b +18 k/+21 k, proto2 a vs b +39 k/+18 k), and without
  them PingCRM is −0.02%. The protected-call functions themselves moved as expected (`vm_call_method` and
  `vm_call_method_each_type` −5.5 k, `rb_obj_is_kind_of` −3 k, `vm_call_protected` +3.6 k Ir/op).
* **Hackatime interpreter +0.18% (+0.24% without allocator)**, outside its A/A of 0.08%: `vm_exec_core` +60 k Ir/op on
  proto in both twins, while proto2 (v2) is −0.01%. proto's `vm_exec_core` is 880 bytes longer than master's (proto2
  v2's 80); the likeliest reading is code layout inside the interpreter loop, not the protected path, whose functions
  again moved down. Not verified further.
* **YJIT** (control): all within ±0.5%, mostly inside the A/A; YJIT compiles protected sends itself.
* **No wall cohort**: no app moves ≥ 1% outside its A/A in the allocator-free measure (PingCRM's steady +0.99% is the
  allocator and in the wrong direction for a win), so per the plan no whole-request wall run was made.
* **h9 ZJIT** is 11–17% below master ZJIT. That is the whole headline branch, not only its protected-send guard; it
  shows the gap that remains on master ZJIT, of which the prototype closes 0.1–0.4%.

## Gaps and failures

* **h9 ZJIT on CASA failed in both twins**: HTTP 500 on `PATCH casa case` (`PATCH /casa_cases/cina-10-1001`) under
  Callgrind, while master and proto ZJIT pass. Outside Valgrind, h9 ZJIT (`--zjit-call-threshold=1`) passed the 9 CASA
  workloads it reached before a 58 s timeout, `PATCH casa case` among them. A debug lane with `CENSUS_DEBUG=1` was spoiled by another lane restoring the CASA database
  mid-run (PostgreSQL `terminating connection due to administrator command`; its log is in `cg.tar.xz` as
  `h9-casa-debug-contaminated`); a clean debug lane is queued after the benchmark-driver run.
* **react-starter-kit master interpreter twin a** first failed (`GET /settings/sessions` 302 instead of 200; most likely
  because `script/census list` for proto and h9 ran that app's workloads on the same SQLite copy at the same time) and was rerun ([rerun.sh](../rerun.sh)).
* **Hackatime proto2 v3 ZJIT**: Valgrind 3.19 itself crashed twice (SIGSEGV in its x86 decoder, `dis_ESC_NONE`, while
  translating JIT code); the same Ruby passes every Hackatime workload under ZJIT without Valgrind
  ([zjit_list.rb](../zjit_list.rb)), and the retry under Valgrind succeeded. Logs kept as `*.failed.log`.
