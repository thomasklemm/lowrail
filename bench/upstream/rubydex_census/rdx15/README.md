# RDX15: dynamic constant paths reported twice (2026-12-29)

Fork branch `dynamic-path-single-diagnostic` at 88352d8ef1, on RDX13's head 7e11d475, Ruby 4.0.9, debug builds.

* `diagnostics.txt`: the 20 inputs of [rdx13/diagnostics.rb](../rdx13/diagnostics.rb) on this head. Calls on and
  assignments from a dynamic path report `DynamicConstantReference` once.
* Census corpus (`rdx13/corpus.rb`, 20 apps): against RDX13, 563 repeated diagnostics go and nothing else changes; no
  diagnostic is left twice at one place.
* Each of the four new match arms fails `dynamic_paths_are_reported_once` when disabled.

Rust suite and clippy pass. The Ruby suite had one failure, a timeout in `test_mcp_server_e2e` while other builds ran;
that test file passes alone, twice, here and on main. The full CI commands still have to run before the review.
