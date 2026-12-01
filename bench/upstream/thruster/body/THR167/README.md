# basecamp/thruster PR 167, backfilled reproduction (2026-12-01)

Base `549ad5877a94` (main), head `19760cb82a8f` (PR head, one Makefile line). Go 1.27.4 linux/amd64 (tarball sha256
`7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840`, the one the PR's author thread used), `GOTOOLCHAIN=local`,
`make dist` run twice per side with an empty GOCACHE; all 16 binaries byte-identical between the two runs of a side.
CPU and Go details: `out/env.txt`. Rerun with `commands.sh` and `commands-rake.sh`.

| claim in the body | result | file |
| --- | --- | --- |
| about 31% smaller; 13.2 to 9.0 MB (linux-amd64), 12.3 to 8.4, 13.4 to 9.2, 12.6 to 8.5 | holds in MiB (bytes / 1048576). In bytes: 13.80 to 9.43 MB (-31.7%), 12.86 to 8.78 (-31.7%), 14.09 to 9.63 (-31.7%), 13.21 to 8.95 (-32.2%). The body's unit "MB" is MiB. gzip -9: -49% to -51% | `out/sizes.tsv`, `out/sizes-summary.tsv` |
| panic traces keep function names and file:line | holds: the PR's probe program and thrust itself (a `panic` added to `NewConfig`, built by `make dist`) print identical traces on base and head | `out/panic-probe.txt`, `out/panic-thrust-*.txt` |
| build info stays, `go version -m` works | holds on all four head binaries; only the module version, vcs.revision and vcs.time differ from base (they follow the commit) | `out/go-version-m-*.txt` |
| `govulncheck` still works | works, with less precision: on thruster itself both report "No vulnerabilities found". On a control binary (x/net v0.17.0), base reports 5 vulnerabilities with their symbols, the stripped build 23, because without a symbol table govulncheck falls back to module-level matching | `out/govulncheck*.txt`, `out/govulncheck-control.txt` |
| `make test` passes | holds on base and head (`internal` ok, `cmd/thrust` has no tests); it does not build or run the dist binaries | `out/make-test-*.txt` |
| stripped binary prints "missing upstream command" | holds, exit 1, same as base | `out/smoke.txt` |
| `make build` unchanged | holds: same command, same 13,943,378 byte size (hashes differ only because vcs.revision is stamped) | `out/make-build.txt` |
| `make dist`, "which `rake release` uses to build the platform gems" | does not hold: `rake package` runs `make dist` (via `gem` and `build:native`); `rake release` depends on bundler's `build` and does not (CONTRIBUTING.md's checklist uses `rake package`) | `out/rake-release-vs-package.txt` |
| "saves about 4 MB per image" | holds: 4.37 MB (linux-amd64, 3.75 MB gzipped) | `out/sizes-summary.tsv` |
