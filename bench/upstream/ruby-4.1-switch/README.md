# Ruby 4.1 switch: raw data

Record: [docs/upstream/ruby-4.1-switch.md](../../../docs/upstream/ruby-4.1-switch.md).

* `ci-4.1.patch`: the `profile` job's 4.1 rows, applied on release day once `ruby/setup-ruby` resolves `4.1`.
* `profile-tests.sh RUBY_PREFIX OUTDIR`: CI's lowrail-profile test command per Rails version and mode.
* `smoke_body.rb`: the `script/upstream-bench` smoke script (A/A only).
* `dry-run-preview2/`: 4.1.0-preview2 (`30054fe83a`, source build with YJIT and ZJIT), Rails main `7fefa9d0c6`.
  * `census.tar.xz`: census labels `p2`/`p22` (preview2, interp/yjit/zjit), `m409`/`m4092` (4.0.9, interp/yjit),
    `m4010` (4.0.10, blog, interp/yjit/zjit); blog, Campfire, Writebook. `m4092`'s `meta.json` shows the `["ruby"]`
    bug fixed in this change.
  * `upstream-bench-smoke.tar.xz`: the run directory (commands, raw Callgrind and wall output, table).
  * `differential/`: `ruby-differential run` outcomes for blog and Campfire, four modes.
  * `profile-tests/`: lowrail-profile test logs, Rails 7.2.4, 8.0.5.2, 8.1.4.1 × interp, yjit, zjit.
