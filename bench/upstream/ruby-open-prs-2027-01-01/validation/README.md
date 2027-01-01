# BT1, URF1 and RUC1 checked by the coordinator (2027-01-01)

A second check, independent of the Astra records beside this directory. `val-run.sh RUBY...` runs the three scripts in
the interpreter and with `--yjit` and `--zjit` at call threshold 1. All builds have both JITs. URF1 and BT1 were merged
together into master `af119e838b`, RUC1 alone.

| Check | 4.1.0 and master `af119e838b` | with the PR |
| --- | --- | --- |
| RUC1, direct call first | `[BUG] vm_call_method: unsupported method type (7)` in all three modes | `NoMethodError` twice |
| RUC1, `send` first | `:m` twice | `NoMethodError` twice |
| URF1, `send`, `public_send`, `method` | `NoMethodError`, `NoMethodError`, `NameError` | `:C` each time, as the direct call |
| URF1, `Object.new != 1` with an unused `Kernel#==` refinement | `NoMethodError`, except `true` with ZJIT | `true` |
| BT1, 48 backtraces over file names, lines and labels | | the same bytes, encoding and validity |
| BT1, 8 with a UTF-16LE file name | `ArgumentError` | formatted |

`test_refinement`, `test_method`, `test_backtrace` and `test_exception` pass on both merged builds in all three modes.
3.4.13 and 4.0.10 were not run again. BT1's performance numbers are measured separately.
