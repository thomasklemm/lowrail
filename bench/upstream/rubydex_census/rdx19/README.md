# RDX19: retry unresolved constant references in the same resolve

Base `308ea86fdf` (main, 2026-12-31), head `cbacb86eea` ([patch](fix.patch)).

## Cause

A trace of the resolver shows it: in the first pass `module Top::X` has to wait, because `Object`'s ancestors are
still partial. `A::B::C` is declared, and looking up `Top` from it completes `Object`'s ancestors, finds nothing and
returns `Unresolved`. That outcome left the reference for the next `resolve()`, although pass 2 creates `Top`. With
`module A::B` the nesting itself waits for pass 2, so `Top` exists by then. Plain nesting two levels deep fails like
the issue's example. The commit before `eb7034c` (Shopify/rubydex pull 906) resolves the issue's case and `eb7034c`
doesn't.

## Results

* [Suites](ci-head.txt): every CI command passes on the head (1,159 Rust and 417 Ruby tests). Main with only the new
  test fails it on [both indexer backends](suite-base-with-test.txt) and passes the other 1,157.
* Open pulls 1080, 1088, 1091, 1102 and 1110 leave [the cases](cases.txt) unresolved. The change merges without text
  conflicts with the 17 open pulls checked (those six with 1101, and ours).
* Order check of pull 1101: 291 of its 1,162 tests fail with the change, all because their `order_dependent` record is
  no longer needed. None reports a new order dependence. On 1102 it is 293. The new test passes the check with the
  change and fails without it. Whichever merges second has to remove those records.
* `fuzz.py`, 3,979 single-resolve inputs from 1,500 programs: 810 resolve more, none loses or changes a reference. 125
  programs depend on file order, on base and head alike.
* `fuzz_edits.py`, 7,500 edit sequences with pull 1119 applied to both sides: a few sequences per 2,500 lose or
  retarget a reference that base resolved. Shrunk, they involve implicit namespaces and stale results after an edit,
  both of which main has too. In the three I rewrote with an explicit namespace, base and head agree.
* [Cost](instructions.txt): 1% to 6% more instructions in resolution on four apps. Wall time was too noisy to claim.
  Mastodon and Discourse have an A/A control, Rails and GitLab don't. The
  [raw Callgrind files](https://github.com/thomasklemm/lowrail-data/blob/69cd1584844fb0218abf5b7b5bb886266d61e3ae/bench/upstream/rubydex_census/rdx19/callgrind-2027-01-01.tar.xz)
  have `/ORB` in place of the home directory.

The measurements above ran on `d609e08864`, which has the same code. The final head only rewrites a doc comment.

## What gets worse

* If a superclass `Client` is known only from `module Client::Config`, a class nested two levels deep that inherits
  from it loses reads below `Client` that main resolves ([cases](astra_rdx.txt), found by Astra). The superclass now
  resolves to the implicit namespace, and that chain ends before `Object`. One level deep, main loses them too. When
  `Client` is defined in the index but found late, the result depends on the file name. Pull 1088 with this change
  resolves that case in both orders, but not the case with a superclass outside the index.
* No read that main resolves is lost or changed in GitLab, Discourse, Mastodon and Rails, in the first three indexed
  together, or in four Ruby installs with their gems.
* [Falling back to `Object`](rejected-object-fallback.diff) for every chain without `BasicObject` fixes those cases and
  many more, but binds too early in others and panics on two of 1,200 edit sequences. Rejected.
* [One edit](astra_rdx_edit.txt) newly reaches the duplicate reference assertion that our pull 1119 fixes, so 1119
  should merge first.
* [Four more cases](second_rdx.txt) (found by the second reviewer): an aliased superclass is treated as absent, a closer
  namespace added by an edit isn't noticed, a deleted constant survives through `private_constant`, and a path falls
  back to a top-level constant (pull 1110). Main gives the same wrong result when `Top` is an explicit module. Before,
  the reference stayed unresolved, or was still pending when the edit came, and so escaped them.
* [An aliased include](one-root.txt) binds to the wrong constant on head and stays unresolved on main, also with an
  explicit `Top`. Main reaches the head's result on a second `resolve` of the same files.
