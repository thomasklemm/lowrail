# Checks on PEV1 head b15cec1cd3 (and BT1 head 54c940128e, same layout under backtrace-format/checks-54c940128e)

btest and test-all with `--parser=prism` and `--parser=parse.y`, JITs off, `-O2`, `TESTOPTS=-j6`, both heads' runs at the same time.

* PEV1: btest 2149/2149 under each parser. test-all Prism 41,465 tests, parse.y 42,519 tests, 1 failure each.
* BT1: btest 2148/2148 under each parser. test-all Prism 41,425 tests, parse.y 42,452 tests, 1 failure each.
* That failure is TestThread#test_handle_interrupt_masks_sigint ("pid N exit 0") in every run. It passes 5/5 alone on
  base 274cfe719a, master 32f2ed2187, BT1 and PEV1, and fails the same way on base when the whole test_thread.rb runs
  (sigint-isolated.txt), so it comes from this orb, not from either change.
* related.txt: test_eval, test_backtrace, test_iseq, test_exception, test_method, test_syntax, test_ast and test/prism,
  0 failures and 0 errors on both heads under both parsers.
