# Rebase of ruby/ruby 19681 onto master (2026-12-03, prepared, not pushed)

Thomas asked to resolve the conflicts, then (same day) to only prepare: he reviews by hand before anything is pushed.

- Old head 5df7fefa50 (built on 3be2b028a7), rebased onto master 62095c5188 as ca0d69adec
  (Thomas Klemm author and committer, no trailers). Patch: [0001-rebased-ca0d69adec.patch](0001-rebased-ca0d69adec.patch).
- One conflict, in `zjit/src/backend/lir.rs` tests: master added
  `test_compile_exits_deduplicates_side_exits_that_restore_the_same_state` where our `test_caller_saved_regs_per_call`
  sits. Both tests kept, master's first. The changed +/- lines of the commit are identical to 5df7fefa50.
- Checks on a dev build of ca0d69adec: `make zjit-test` 2073/2073 (both tests pass), btest with
  `--zjit-call-threshold=1` 2150/2150, test_zjit_cli.rb 33 tests 0 failures.
- To push after Thomas's OK: `git push --force-with-lease=thomasklemm/zjit-caller-saved-regs-stopgap:5df7fefa50a617f5727704e82df7942de80af3f5 fork ca0d69adec:thomasklemm/zjit-caller-saved-regs-stopgap`. Code only, no comment (Thomas comments himself).

## Pushed 2026-12-08

Thomas asked to update and push, no comment. Rebased again onto master e8415313f5 without conflicts as 691cf3d3c4
(changed lines identical to ca0d69adec), pushed with a lease on 5df7fefa50. Checks: zjit-test 2096/2096, btest
`--zjit-call-threshold=1` 2155/2155, test_zjit_cli.rb 33 tests 0 failures. No comment posted.
