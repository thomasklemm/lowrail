# Correctness: master, proto and proto2 on fb69fe293b

Release builds of ruby/ruby `fb69fe293b`: master, proto ([proto.patch](../patches/proto.patch), with the
release/acquire `call_` fix) and proto2 v3 ([proto2.patch](../patches/proto2.patch), the diff of `a3a8cd32b5`: restructured miss path,
Ruby::Box guard, attr_writer fix). Runner: [tests3.sh](../build/tests3.sh) (the same commands as the first master and
proto runs), on the a1.xxlarge orb, `-j6`. Logs: [logs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/protected-calls/tests/logs.tar.xz), exit codes: [summary.txt](summary.txt).
Two earlier proto2 builds were tested too, with the same results: v1 (no write barrier on `caller_klass`,
[superseded-proto2-v1.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/protected-calls/tests/superseded-proto2-v1.tar.xz)) and v2 (`4876416b0e`,
[superseded-proto2-v2.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/protected-calls/tests/superseded-proto2-v2.tar.xz)).

| suite (run options) | master | proto | proto2 v3 |
| --- | --- | --- | --- |
| `make btest` | PASS 2150 | PASS 2150 | PASS 2150 |
| `make btest RUN_OPTS=--yjit-call-threshold=1` | PASS 2146 | PASS 2146 | PASS 2146 |
| `make btest RUN_OPTS=--zjit-call-threshold=2` | PASS 2149 | PASS 2149 | PASS 2149 |
| `make test-spec` | 33,773 examples, 0 F, 2 E | same | same |
| `make test-spec SPECOPTS="-T --zjit-call-threshold=2 --repeat 2"` | 67,544, 0 F, 4 E | same | same |
| `make test-all` | 41,520 tests, 1 F | 41,528, 1 F | 41,526, 1 F |
| `make test-all RUN_OPTS=--yjit-call-threshold=1` | 41,549, 1 F | 41,545, 1 F | 41,559, 1 F |
| `make test-all RUN_OPTS=--zjit-call-threshold=1 EXCLUDES=test/.excludes-zjit` | 41,512, 1 F | 41,498, 1 F | 41,553, 1 F |
| `test/ruby/test_yjit.rb` (`--yjit-call-threshold=1`) | 159, 0 F | 159, 0 F | 159, 0 F |
| `make zjit-check` (`zjit-test` with cargo-nextest 0.9.152, `ZJIT_TEST_FEATURES=disasm`, then `test_zjit_cli.rb`) | 2057 passed | 2056 + 1 flaky | 2056 + 1 flaky |

* The same failures everywhere, environmental: `TestThread#test_handle_interrupt_masks_sigint` (SIGINT in the orb's
  sandbox) and `Process.clock_gettime` `CLOCK_BOOTTIME_ALARM` / `CLOCK_REALTIME_ALARM` (`EINVAL`). Test counts vary
  with `-j6` scheduling and proto2 adds one test (`test_protected_method_called_from_different_caller_classes`, which
  passes in the interpreter and with `--zjit-call-threshold=1`).
* `test/ruby/test_zjit.rb` doesn't exist on this master (only `test_zjit_cli.rb`, which `zjit-check` runs); ZJIT's own
  tests are the Rust suite.
* `zjit-check` fails to build its tests without `ZJIT_TEST_FEATURES=disasm` (`CodeBlock::disasm`) on all three; with
  it, the one failure is `codegen::tests::test_profile_frames_during_direct_jit_to_jit_entry` ("rb_profile_frames was
  not called from SIGPROF handler"). It is flaky on master too: three full reruns each gave master 1 of 3 passing,
  proto 2 of 3, proto2 2 of 3 ([zjit-test-x3.log] in the logs), and 20 isolated runs passed 20/20 on all three.
* **Differential probe** (`probe.rb`, 379 lines, [../probe](../probe)): master, proto, proto2 (v1, v2 and v3) and h9 identical in the
  interpreter, `--yjit`, `--yjit --yjit-call-threshold=1`, `--zjit`, `--zjit --zjit-call-threshold=1` and `=2`; master
  identical across all modes.
