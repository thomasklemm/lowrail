# RDX15: dynamic constant paths reported twice (2026-12-29)

Fork branch `dynamic-path-single-diagnostic` at a009932a69, on RDX13's head 7e11d475, Ruby 4.0.9, debug builds.

* `diagnostics.txt`: the 20 inputs of [rdx13/diagnostics.rb](../rdx13/diagnostics.rb) on this head. Calls on and
  assignments from a dynamic path report `DynamicConstantReference` once.
* Census corpus (`rdx13/corpus.rb`, 20 apps), run on 88352d8ef1, before the guards were shortened: against RDX13, 563 repeated diagnostics go and nothing else changes; no
  diagnostic is left twice at one place.
* Each of the four new match arms fails `dynamic_paths_are_reported_once` when disabled (also on 88352d8ef1).
* `paths.rs`: the reviewer's comparison of 2,015 inputs per backend against RDX13. Only repeated diagnostics go, and
  every distinct one stays exactly once. The shortened guards gave byte-identical output.

The Linux CI commands pass on a009932a69.
