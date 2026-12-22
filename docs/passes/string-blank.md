# String blank backport: parked on timeout semantics

2026-10-21. **Parked; no pass implemented, no request cohort started.** The positive
[micro price](next-levers.md) prompted a proposed guarded-tier
`backport/string_blank`: deliver the Rails-main body as the original
`String#blank?` definition in Active Support 8.1.4's `object/blank.rb` ISeq,
through the existing `load_iseq` seam, with no Lowrail wrapper or hot guard.
The exact candidate is Rails
[`3f0b6751`](https://github.com/rails/rails/commit/3f0b675158e8284241bb1213c00375bc1fb9c52f),
including the ASCII fast paths from
[`7234e94d`](https://github.com/rails/rails/commit/7234e94d0b007055126a3fd55115db8e3beb8568)
and [`7ef6a408`](https://github.com/rails/rails/commit/7ef6a40816e3765e20e5ee8c5c1d586983935da4).

This would preserve ordinary VM dispatch after **redefining `blank?`
itself**. It does not preserve the dependencies and observations of the old
body. An upstream API implementation change can be appropriate for a Rails
upgrade without being an exact Lowrail replacement relative to 8.1.4.

## Fact inventory before implementation

| Fact / boundary | Exact without another check? |
|---|---|
| Installed gem/version/body, original compiler options, actual input ISeq and delivery source | Build/source allowlists and the existing loader fingerprint can certify this finite body. They cannot certify its future callees. Missing/stale/unknown build must remain a no-op. |
| Later replacement/removal/prepend of `String#blank?`, including suppressed hooks | Yes for ordinary dispatch: VM method lookup selects the app's new method. Warmed direct-redefinition probe passes. Saved old handles and tracing remain separate delivery observations, not removed by a source allowlist. |
| `empty?` | Both bodies call it first and preserve its truthiness/early return. It may run app code before any later check; do not assume it is native or nonmutating. |
| Actual receiver `ascii_only?` and `getbyte` | **No.** Newly observable dynamic calls, including subclasses/singletons/private methods and exceptions. Replacing the containing method's ISeq does not make these native. Captured native calls would instead bypass overrides; that is another behavior change. |
| `String::BLANK_RE` | **No.** The regexp literal is frozen, but its constant binding is not. Both definitions resolve it live; only the old body does so for nonempty ASCII. Delivering it in the same file does not prohibit later replacement. |
| `Regexp#match?` and regexp policy | **No.** A frozen regexp does not freeze its class method table. The old ASCII path invokes it; the new path does not. Wrappers/events and timeout exceptions are observable. Both global and per-Regexp timeouts need independent nil checks; the reproduced counterexamples below use ordinary native Strings. |
| `String::ENCODED_BLANKS`, `Concurrent::Map#[]`, default block | Mutable map, not a frozen constant value. Non-ASCII fallback retains the live lookup; it depends on current `encoding` dispatch and encoding compatibility errors. No certificate may replace it by a boot snapshot. |
| `Regexp.new`, `BLANK_RE.source/options`, String `encode`, `Regexp::FIXEDENCODING`, `Encoding::CompatibilityError` | Live dependencies of the retained map/default/rescue path. Same source establishes the initial definitions, not immutability. Callback changes before/during that path must remain observable. |
| Integer comparisons, equality and `+` in the new byte loop | New Ruby method-dispatch dependencies. Native results alone do not certify unmodified Integer operations. |
| Invalid encodings, Unicode whitespace and String storage | Finite native-value differential evidence is green below; it does not close overrides, callbacks, tracing or the mutable facts above. |

An entry-only native-method or constant check is insufficient if `empty?`
or another callback changes a later fact. A full guard/continuation design
would be a different candidate and must first pay for all these boundaries.
There is **no guardless exact price** to take to request measurement here.

## Executed differential gate

The reproducible [audit/fuzzer](https://github.com/thomasklemm/lowrail/blob/engine-archive-2026-12-21/bench/string_blank_backport_audit.rb)
reads the two SHA-256-allowlisted sources, substitutes **only** the method
definition in the old file, then compiles/evaluates that complete ISeq in a
disposable process. The old UnboundMethod and new definition therefore share
the real String lexical constants. This is not a production installer or a
subclass-only specimen. `bind_call` is used for comparison, not pricing.

On **Ruby 4.0.7 and Ruby 4.1.0-preview1**, each run compares **236,416** cases
with seed 41231: 105,472 single-byte cases, 7,300 Unicode/boundary cases,
123,600 seeded byte strings and 44 long cases. All **103** bundled encodings,
including dummy encodings and invalid sequences, are considered; transcode
failures are not silently turned into another encoding. Each case tests
frozen/unfrozen String and an ordinary String subclass. Long cases include
one million ASCII bytes and 100,000 Unicode spaces. **Zero ordinary-value
or exception differences** occur on either target.

The installed-body Rails 8.1.4 ActiveSupport
`test/core_ext/object/blank_test.rb` also passes old/new: **4 tests / 433
assertions / 0 failures / 0 errors / 0 skips** per arm on 4.0.7. These tests
do not exercise the failing extension boundaries:

| Warmed public probe | 8.1.4 | Main body |
|---|---|---|
| Suppress subclass `method_added`, define `ascii_only? = true`, Unicode space | true | false |
| Suppress subclass `method_added`, define `getbyte(*) = 120`, ASCII space | true | false |
| New `ascii_only?` dispatch raises on `"x"` | false | RuntimeError |
| Replace `String::BLANK_RE` with `/\Anever\z/`, ASCII space | false | true |
| Suppress `Regexp.method_added`, observe `Regexp#match?`, `"x"` | false + one event | false + zero events |
| Suppress `String.method_added`, redefine `blank?` after two warm calls | new method's sentinel | identical sentinel |

The first five differences reproduce on **both** Ruby targets. The last
control validates the proposed dispatch argument, but cannot certify the
other five. Decision: **refuse the guardless backport**, retain the upstream
upgrade recommendation, and do not run its conditionally authorized app
verify/request cohorts. No default or runtime selection changes follow.

## Subsequent decision: sealed candidate #3

The owner separately authorized a sealed design, **after** the six additional
sealed-only quarantines, the central production TracePoint fix and publication
of generic sealed eligibility. Its show micro budget is −118,626 interpreter /
−155,248 YJIT Ir, zero objects, approximately 1.4% of interpreter request work.
This is neither a request measurement nor a default promotion.

Post-seal method mutation is SEAL001; constant rebinding and mutable framework
tables are SEAL001/008; delivery/trace observations require SEAL009 acceptance.
Existing subclass overrides are not violations that can be excused by that
contract. At seal time inventory effective owners/bodies/visibility of
`empty?`, `ascii_only?`, `getbyte` and `match?` across String subclasses and
existing instance singleton overrides, as well as the native String/Regexp/
Integer dependencies and original constants. Refuse on an existing override
or an unproved receiver boundary. An ObjectSpace/subclass scan alone must not
be described as proving unseen future instances; refuse an unproved input
boundary rather than adding a second old-body path. Encoding-map cache
population remains live and needs an explicit policy, not an indiscriminate
freeze of that working framework cache. The [main report](next-levers.md#sealed-candidate-3-not-a-guardless-backport)
records the sequence; no new delivery tier is proposed.

The delivery analysis remains a prerequisite **if revived**, not permission
to implement it. Keep the original body for the entire boot; certify at seal
time, refusing escaped `Method`/`UnboundMethod` handles, then install an ordinary
`def` with the original owner/name/source path/parameters. No prepend or hot
guard. Cold `load_iseq` substitution fails this boundary because it changes
boot behavior before the seal-time facts can be checked; a later refusal
cannot undo those effects or recall saved handles. Neither that variant nor
an activation-seam implementation is built.

### Timeout policy: refuse, including in sealed mode

Further probes on **both 4.0.7 and 4.1-preview1** hold a timeout policy fixed
before either body runs. With global `Regexp.timeout = 0.000001`, one million
ASCII spaces make 8.1.4 raise `Regexp::TimeoutError` while main returns true;
replacing the final space by `x` makes old raise/main return false. The same
disagreement occurs at 0.001 seconds on 4.0.7. Nil-timeout controls agree.
There is no subclass override or post-seal mutation to excuse. Ordinary
exceptions are not excluded by SEAL009.

Global nil alone is insufficient: with it nil, a **frozen** replacement
`BLANK_RE` with identical source/options but `timeout: 0.000001` gives the
same old-exception/new-true result on both Rubies. A Regexp's local timeout
is set at creation; neither target exposes an instance `timeout=` setter.
The audit retains these three timeout counterexamples permanently.

Decision: **build refusal**, not a second old-body path. Certify native getter
identities and require global `Regexp.timeout.nil?`, `BLANK_RE.timeout.nil?`
and nil local timeouts on every already-cached `ENCODED_BLANKS` Regexp, with
the original map/default factory so future entries preserve that policy.
Do not disable an app's timeout to manufacture eligibility or a benchmark.

Post-seal policy was a separate detector gap. `memo/uri_join` calls a captured
native global timeout getter **on every entry**, so nil → nonnil resumes the
original operation even without an invalidation hook. That is a live runtime
check, not seal detection. The proposed wrapper-free blank body has no such
check. With `Regexp` and `String` explicitly inventoried, a public
`Seal.install` / `activate` / test checkpoint probe sets the global timeout
after sealing and originally observed **epoch 0 → 0, empty ledger** on both
targets. The independent seal-check fix captures the native timeout getter
and compares its result at setter return. Real changes emit **proven SEAL005**
rows with before/after values and advance the epoch. The regression first
fails with epoch zero, then passes on both Rubies: nil → 0.001 → nil emits
two proofs even when restoration occurs before a checkpoint and the setter
was saved before the seal. Same-value and rejected-negative assignments
remain clean. This is test-only observation, not production enforcement or
a `blank?` certificate; all refusal boundaries above remain required.

Actual boot observations, Ruby 4.0.7, lowering off (not support claims):

| Apps / boot environment | Global timeout | `BLANK_RE.timeout` | Cached encoded regexps |
|---|---|---|---|
| Blog / production | **1.0 s** | nil | not recorded |
| Campfire / production | **1.0 s** | nil | empty |
| PingCRM / production | **1.0 s** | nil | empty |
| Redprints / production | **1.0 s** | nil | empty |
| Starter / production | **1.0 s** | nil | empty |
| CASA, Fizzy, CodeTriage / test | **1.0 s each** | nil each | empty |
| Writebook / test | nil | nil | empty |

These are real `config/environment` boots; CASA explicitly uses the overlay's
Ruby 4.0.7 rather than its stale 4.0.6 mise pin. The four compatibility rows
are test-environment facts only, not production certificates. In particular,
the priced blog show is **ineligible under the nil-global-timeout refusal**.
Final owner decision: park candidate #3 in the stacking backlog. **Zero of
five core apps are eligible**, and the conditional show budget is <2%, micro
only. Keep the upstream Rails body as the upgrade path. Do not change app
policy, implement a pass or start a request cohort; no Lowrail request saving
is credited.

Reproduce with the pinned main file downloaded to a scratch path:

```sh
mise exec -- ruby bench/string_blank_backport_audit.rb /tmp/upstream-blank.rb
mise exec ruby@4.1.0-preview1 -- ruby bench/string_blank_backport_audit.rb /tmp/upstream-blank.rb
# Prepared by script/rails-suite --prepare; set its actual Gemfile path:
BUNDLE_GEMFILE=/tmp/next-levers/rails-l3/Gemfile mise exec -- bundle exec ruby \
  -I.corpus/rails/activesupport/test .corpus/rails/activesupport/test/core_ext/object/blank_test.rb
BLANK_FRAMEWORK_TEST="$PWD/.corpus/rails/activesupport/test/core_ext/object/blank_test.rb" \
  BUNDLE_GEMFILE=/tmp/next-levers/rails-l3/Gemfile mise exec -- bundle exec ruby \
  -I.corpus/rails/activesupport/test bench/string_blank_backport_audit.rb /tmp/upstream-blank.rb
```

The script prints `guardless_exact: false`; successful execution is not a
passing exactness certificate. The [pricing report](next-levers.md) remains
a positive native-input micro, not an exact guarded/default request win.

## Timeout-observer verification before the hook-free-loader boundary

The public regression fails without the detector (expected epoch 2, actual
0), then the complete `gem/test/seal_test.rb` passes **16 tests / 62 assertions**
on both Rubies. Full `gem` `rake test`, without test exclusions: **4.0.7:
132 / 4,935, zero failures/errors, 6 skips; 4.1-preview1: 132 / 3,990, zero
failures/errors, 13 skips**. Cargo: **35 unit + 1 corpus/MCP + 3 verifier**
tests pass. These gates include the published targeted-initialize tracing
change, but precede the pending hook-free-loader integration; they do not
certify that later code state.

The 4.0.7 run selects the original corpus; 4.1 uses disposable blog/Campfire
copies with the documented [source-dependency overlay](../ruby-4.1.md#follow-up-step-2-source-dependency-workaround-and-correctness).
Only those copies add exact Nokogiri 1.19.4 with `force_ruby_platform: true`
and platform `ruby`; loaded SQLite/Nokogiri/FFI versions are unchanged.
SHA256 checks confirm both original Gemfiles/locks are untouched. The three
corpus tests also pass separately on the preview: **3 / 31, no skips**.
The 13 full-suite skips are unavailable Freezolite/require-hooks (2), prepared
framework fixtures (2), Vite-backed fixtures (2), RSpec (2), legacy real-blog
paths (4), and the existing Ruby-4.0.7-only cold sealed-link fixture (1).

Retained setup failures are not code regressions or passing support gates:
initially selecting original native-gem bundles on 4.1 fails three corpus
boots; an absent-overlay diagnostic skips those tests and is not credited;
leaking `BUNDLE_FROZEN=true` into the unit suite prevents three temporary view
fixtures from creating their locks. The final full run uses the prepared
source overlay, no global frozen flag and no exclusions. No pass, app policy,
production default or measured cohort changed to obtain these results.

## Publication gates after the hook-free loader

Rebased onto the published loader boundary
[`2d1ad72`](https://github.com/thomasklemm/lowrail/commit/2d1ad72), the complete
Ruby suites pass with no exclusions: **4.0.7: 139 tests / 5,294 assertions,
zero failures/errors, 5 skips; 4.1-preview1: 139 / 4,349, zero failures/errors,
12 skips**. The same original-corpus/source-overlay split above is retained;
these are not new app or acceleration support claims. Cargo passes **35 +
1 + 3** tests. After rebasing again onto the independently published doctor
change [`01cfc45`](https://github.com/thomasklemm/lowrail/commit/01cfc45), Cargo
passes unchanged and the affected seal/doctor tests pass **18 / 93, no skips**
on each Ruby. The full suites were on the loader boundary, not falsely
attributed to the later doctor head. Only the test observer, regression,
audit specimen and documentation are published by this work; no blank pass,
production wrapper, application timeout change or measurement cohort.
