---
id: AMD1
repo: rails/rails
kind: perf
area: Active Model, attribute methods
reviewer: "hmcguire-shopify (lazy call_arg inspection in the same function, #58905)"
branch: thomasklemm/attribute-method-names
head: "e97b531a7c7b259096cad1b09e690cbf764e22eb"
base: main
built_on: "8b77cc819b"
depends_on: []
stacked_on:
alternative_of:
impact: "Every model's first define_attribute_methods in every process (lazy after fork in each worker). Candidate (method names interpolated instead of String#%, proxy namespace Symbol built once per pattern): micro per attribute 4.0.10 no JIT 98.1 -> 86.5 us (-11.8%, A/A -0.4%), master ZJIT -11.7%, YJIT -11.9%; objects 116 -> 97 per attribute; Callgrind 4.0.10 no JIT -6.0% per 10-column model (A/A 0.02%). Per worker after fork (a1.large, 4.0.10, Casa, Hackatime, Writebook, Pingcrm, 24 workers per arm): first request and first cycle inside A/A in every app; attribute methods are 7-10% of a worker's first cycle, so the cut is about 1% of it."
evidence: ["bench/upstream/attr_methods/README.md", "bench/upstream/attr_methods/data", "bench/upstream/attr_methods/body/cg-4.0.10"]
rank: 99
risky: false
state: closed
pr:
note: "2026-11-30 (boot and memory lead 4, bench/upstream/attr_methods/README.md): DROP, held as a parked idea. Built locally on main 8b77cc819b as e97b531a7c (patch in the record, never pushed, no fork branch). Probe: 1,060 generated methods identical (names, visibility, owners, parameters, source locations, call results) over aliases on model and abstract parent, enum, store/store_accessor, custom and virtual attributes, odd and Unicode column names, title_was next to title, STI, keyless and string primary keys, dangerous names, ActiveModel::Attributes and custom affixes; one difference outside UTF-8: String#% and interpolation pick the result encoding differently (UTF-16LE name raises on the candidate; US-ASCII prefix + binary suffix gives ASCII-8BIT instead of UTF-8), to fix before any revival. Per-worker cohort on a1.large (Intel Xeon @ 2.60GHz, core 3, 6 rounds x 4 workers, base/candidate/base): no first-request or first-cycle change outside A/A (Pingcrm's -6.6% cycle cell is six times the 1.6 ms saved in attribute definition, noise); all-models window -8.2% Casa, -16.5% Pingcrm, 0% Hackatime, Writebook inside A/A. ZJIT per worker not run (no master app bundles; micro share equal under ZJIT). No reviews started: the candidate didn't hold up. Revive only with a design that defines fewer methods per attribute (a Rails design question) or an app where attribute methods dominate a worker's first requests."
passes: []
---

# Build attribute method names without String#% and reuse proxy namespaces

Defining a model's attribute methods formats each pattern's method name with `String#%` and builds a namespace
Symbol for every attribute and pattern, although the namespace depends only on the pattern. This interpolates the
name and builds each pattern's namespace once, next to the `define_method_*` Symbol it already keeps.

Draft only, never reviewed; see the note. Not for posting as it stands (encoding difference, no measurable effect
per worker).
