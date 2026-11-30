# Checks on PEV1 head 7179df3980

btest and test-all with `--parser=prism` and `--parser=parse.y`, JITs off, `-O2`, `TESTOPTS=-j12`.

* btest: 2149/2149 under each parser.
* test-all: Prism 41,523 tests, parse.y 42,526 tests, 1 failure each: TestThread#test_handle_interrupt_masks_sigint,
  which fails the same way on base 274cfe719a when test_thread.rb runs and passes alone
  (../checks-b15cec1cd3/sigint-isolated.txt), so it comes from this orb.
