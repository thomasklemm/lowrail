---
id: CKS1
repo: rails/rails
kind: perf
area: Action Dispatch, cookies
reviewer:
branch: thomasklemm/cookie-jar-symbolize-once
head: "18cf5776deec321e787134a6e94231c1d91cab68"
base: main
built_on: "8b77cc819b"
introduced_by:
depends_on: []
tracker: []
stacked_on:
alternative_of:
evidence: [bench/upstream/cks1/body/CKS1-jar, bench/upstream/cks1/body/CKS1-jar-zjit, bench/upstream/cks1/body/CKS1-jar-wall-zjit, bench/upstream/cks1/cks1_callback_repro.rb, bench/upstream/cks1/body/CKS1, bench/upstream/cks1/body/CKS1-zjit, bench/upstream/cks1/census, bench/upstream/cks1/probe-rows.tar.xz, bench/upstream/cks1/probe-summary.txt]
impact: "Every cookie written through a signed, encrypted or permanent jar (every Rails app with the default cookie session store writes one on each request that loads the session; census 14 lead C: 0.32% mean / 59 of 71 workloads interpreted, 0.59% / 27 under YJIT). AbstractCookieJar#[]= symbolized the options and CookieJar#[]= symbolized them again (three times for permanent.signed). Per write: session cookie -8.4% instructions interpreted, -9.1% ZJIT, 2 objects fewer, ZJIT wall -7.8% [-9.0, -7.1] (A/A -0.7% [-2.0, +1.0]); permanent.signed 4 objects fewer. Whole request: below the census A/A on blog (sampled symbolize_keys! self cost about halves); minimal-app session write -0.9% ZJIT (A/A 0.15%). Path runs on Rails main and Ruby master."
rank: 3
risky: false
state: closed
pr:
note: "2026-11-30 (HELD by the lead, boundary not accepted): (1) head loses secure and httponly where main keeps them, when user code adds String keys mid-write; that is a safety property, and DECISIONS exempts escaping and SQL safety from accepted boundaries for that kind of reason; opus's point that main's plain jar already drops such keys explains the inconsistency but does not make head safe where main is. (2) No census request moves outside its A/A in any mode (blog +0.00% interpreted, -0.20% YJIT); the brief drops a candidate without a measurable effect, and the per-call wins (-8.4% interp, -10.1% YJIT, -9.1% ZJIT Ir, ZJIT wall -7.8%) and minimal-app -0.9% do not clear that bar alone. Reopen only if Thomas accepts the boundary, a shape keeps main's re-symbolize without a guard, or a request-level effect shows outside the A/A. If revived, CKS1 is the other cookie-jar work MK1 waits for (MK1: open only together with other cookie-jar work). No Astra pass, not opened; review threads left unarchived. Earlier: 2026-11-30 (held, coordinator decides): thermos-sol (changes) found, and the builder reproduced, that user code running during commit (value as_json/marshal_dump, a custom serializer, a default proc read in expiry_options, name.to_s) can add String keys to the caller's options Hash; main's second symbolize_keys! made them options, head drops them (as_json adding \"secure\"/\"httponly\": main withholds the cookie over HTTP, head sends it without both). No real caller found; the only fixes are a guard DECISIONS rejects or the revert. Reviewers split: thermos-sol recommends hold; opus (delta, nothing new found) judges it outside the contract, since main's plain jar already drops String keys added mid-write and Symbol keys behave identically (record text in README). Options: accept as outside the contract (merged body sentence to both reviewers for one confirm, then Astra once, then open), or park. opus (changes) approves the code and widened boundary 3 to prepends/overrides/singletons on any jar's []=, custom AbstractCookieJar subclasses whose commit adds String keys, and to_sym returning a String (record README). Astra not run. 2026-11-30: built on main 8b77cc819b (record bench/upstream/cks1/README.md). Accepted boundaries outside the contract, kept out of the body: a prepend/override of CookieJar#[]= (class :nodoc:) no longer sees writes from chained jars or the session store (GitHub code search: released overrides prepend handle_options or write_cookie?, both still called); a Hash subclass or singleton overriding symbolize_keys!/transform_keys! sees fewer calls; jar.send(:[]=, ...) on a chained jar returns the stored value instead of the options Hash (assignment syntax returns the right-hand side either way)."
ownership: {date: 2026-11-30, checked: ["open PRs naming to_header, set_cookie that change actionpack/lib/action_dispatch/middleware/cookies.rb"], hits: []}
passes:
  - {reviewer: thermos-sol, head: "18cf5776deec321e787134a6e94231c1d91cab68", orb: T-01a22e24-c1a8-72f0-b9cb-71f84f19b796, date: 2026-11-30, verdict: changes, open: "Must-fix: user code during commit (as_json, marshal_dump, custom serializer, default proc, name.to_s) and keys whose to_sym returns a String add non-Symbol options that head no longer symbolizes; 44/70 fixed-time rows differ, all match with @parent_jar[name] = options restored; recommends hold. L1. All 15 Ir and 15 object cells recalculated from raw files, JIT counters flat. Three README boundaries acceptable alone; set_cookie name fine. Non-blocking: probe row counts and 9-key wording (applied in README)."}
  - {reviewer: opus, head: "18cf5776deec321e787134a6e94231c1d91cab68", orb: T-01a22e25-02ad-7455-bf4b-bb2009e46669, date: 2026-11-30, verdict: changes, open: "Code and design approved; added test is the right one (mutation fails only it). Must-fix: body says changes the session, the store writes on every request that loads it (applied); README boundary 3 widened to six demonstrated cases on :nodoc: overrides and absurd keys, includer list corrected, stale wall links (applied). Delta about the thermos-sol finding sent after its verdict."}
---

# Symbolize cookie options once in signed and encrypted jars

While profiling a few Rails apps, cookie writes showed `symbolize_keys!` running more than once on the same options. A signed, encrypted or permanent jar symbolizes the options in `[]=` and then assigns them to its parent jar, whose `[]=` symbolizes them again, so `cookies.permanent.signed` does it three times. The cookie session store writes the session through the encrypted jar, with its session options merged in, on every request that loads the session.

This moves what `CookieJar#[]=` does after symbolizing into `set_cookie`, which the chained jars call with their already symbolized options. `[]=` on every jar still symbolizes the caller's Hash in place, as before.

Callgrind instructions per cookie write on a fresh request, Ruby 4.0.10, no JIT:

| | main | this change |
|---|---:|---:|
| session cookie (encrypted) | 228,912 | 209,698 |
| `cookies.signed[]=` with options | 305,165 | 298,882 |
| `cookies.permanent.signed[]=` | 216,354 | 208,507 |

Each write allocates 2 objects fewer, and `cookies.permanent.signed[]=` 4 fewer. With YJIT on Ruby 4.0.10 and ZJIT on Ruby master the instruction counts fall by a similar share.

## For Thomas

Before: `cookies.signed[:x] = { value: 1, expires: 2.weeks }` calls `symbolize_keys!` on the options Hash in the signed jar, signs the value, then calls `cookies[:x] = options` on the plain jar, which calls `symbolize_keys!` again on a Hash that already has Symbol keys. The session store does this on every session write. After: both jars keep `[]=` as the entry point that normalizes the options, and the work after normalizing lives in `set_cookie`; a signed jar calls its parent's `set_cookie`, so the Hash is symbolized once. Safe because `[]=` itself is unchanged for callers: String keys are still symbolized in the caller's Hash, and the stored options, headers and read-back values are identical across 340 cases in the probe.
