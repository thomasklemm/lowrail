# CKS1: symbolize cookie options once in signed and encrypted jars (census 14 lead C)

Queue item [CKS1](../pr-queue/items/CKS1.md). Rails main `8b77cc819b` (2026-11-30), branch
`thomasklemm/cookie-jar-symbolize-once` at `18cf5776de` on thomasklemm/rails. Ruby 4.0.10 (`a704b7cd95`, mise) for
the interpreter and YJIT; Ruby master `0d399335b7` built here with `--enable-zjit --enable-yjit --disable-install-doc`
(`ruby 4.1.0dev (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux]`, rustc 1.100.1, prefix
`~/rubies/master-0d399335b7`) for ZJIT. All numbers from one a1.xxlarge orb (Intel(R) Xeon(R) Processor @ 2.60GHz,
16 vCPUs), Valgrind 3.19.0 with the 512 MiB brk (`script/bench-valgrind`).

## The change

`AbstractCookieJar#[]=` (signed, encrypted, permanent) symbolized the options and assigned them to its parent jar, whose
`[]=` symbolized them again: twice for `signed`/`encrypted`, three times for `permanent.signed`. The cookie session store
writes through `signed_or_encrypted[]=` with 11 keys (value, same_site and the 9 session options) on every request
that loads the session (rack-session commits any loaded session; opus review, `cks1_session_read.rb`).

Head splits each `[]=` into the normalizing entry point and `set_cookie(name, options)`, which does the rest; a chained
jar calls its parent's `set_cookie`. Described out loud:

* `CookieJar#[]=`: symbolize a Hash in place, or wrap a plain value as `{ value: }`; then `set_cookie`.
* `CookieJar#set_cookie`: what `[]=` did after symbolizing (unchanged lines).
* `AbstractCookieJar#[]=`: the same normalization; then `set_cookie`.
* `AbstractCookieJar#set_cookie`: `commit` (serialize, sign or encrypt, set expiry), then the parent's `set_cookie`.

flog: `CookieJar#[]=` 19.4 → `[]=` 3.8 + `set_cookie` 16.0; `AbstractCookieJar#[]=` 4.2 → 3.8 + `set_cookie` 2.2.
RuboCop: no offenses. Readability L1 (one new method name per class, same lines).

## Tests

* New `test_permanent_signed_cookie_with_string_keys` (cookies_test.rb): a permanent signed cookie with String keys
  keeps path, expiry and HttpOnly. Passes on main and head; with the remaining `symbolize_keys!` in
  `AbstractCookieJar#[]=` removed it is the only failure of 152 (no existing test covered String keys through a
  chained jar).
* Action Pack suite on head, Ruby 4.0.10: 4,553 runs, 21,757 assertions, 0 failures, 0 errors. Cookie, cookie store
  and flash tests: 205 runs, 0 failures on base and head.

## Exactness (DECISIONS checklist) and differential probe

[`cks1_probe.rb`](cks1_probe.rb) runs 10 jar chains (plain, permanent, signed, encrypted, signed_or_encrypted and the
permanent combinations in both orders) × 30 inputs (plain values, Symbol and String keys, mixed key collisions,
`domain: :all`/`"all"` with `tld_length`, Array and Proc domains, Duration and nil expires, frozen Hashes,
HashWithIndifferentAccess, OrderedOptions, a Hash subclass logging `[]`/`[]=`, subclasses and a singleton overriding
`symbolize_keys!`/`transform_keys!`, a default proc, a key whose `to_sym` raises, a non-Symbol `to_sym`, oversized
values, secure cookies), plus repeated writes, a preset equal value and a committed jar, in four passes: plain, a
prepended `handle_options` (as OSC/ood_appkit does), a prepended `CookieJar#[]=`, and the serializer upgrade path
(marshal cookie read with `:hybrid`, which rewrites itself through `self[name] =`). For each case: return value of
`public_send(:[]=)`, exception, the caller's Hash afterwards and whether it is the stored object, `@set_cookies`, the
jar, upgraded names, the `set-cookie` header (encrypted values masked) and the value read back through a fresh
signed or encrypted jar. Rows: [`probe-rows.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/cks1/probe-rows.tar.xz), classified in
[`probe-summary.txt`](probe-summary.txt) by [`probe_classify.rb`](probe_classify.rb).

Result: the plain, prepend_handle_options and prepend_writer passes each contain 340 rows; the serializer-upgrade pass
contains two rows. These rows agree after excluding the recorded return-value and call-log differences. The
differences:

1. `jar.public_send(:[]=, name, x)` on a chained jar returned the options Hash (the value of `@parent_jar[name] =
   options`) and now returns the stored value. Assignment syntax returns the right-hand side either way; no caller in
   Rails uses the return value. Outside the contract.
2. A subclass or singleton overriding `symbolize_keys!` (or `transform_keys!`) is called once instead of two or three
   times on chained jars. That is the change.
3. A prepend, override or singleton method on `[]=` of any jar (`CookieJar`, `AbstractCookieJar` or its subclasses, all
   `:nodoc:`) no longer sees writes arriving from a jar chained in front of it; the outermost jar's `[]=` still runs,
   so the session store's write still reaches a prepend on the encrypted jar. A custom `AbstractCookieJar` subclass
   whose `commit` adds String-keyed options no longer has them symbolized by the parent, and a key whose `to_sym`
   returns a String is converted once instead of twice. GitHub code search (`CookieJar.prepend`,
   `CookieJar.class_eval`, `AbstractCookieJar`, `ChainedCookieJars`, the jar class names): released overrides prepend
   `handle_options` (OSC/ood_appkit) or `write_cookie?` (Mastodon and its forks), both still called on the same path;
   openstax/accounts' `SsoCookieJar` merges `Rails.application.secrets` options, which Rails deep-symbolizes, and runs
   Rails 6.1; Spree's specs only add a reader. (Widened by the opus review, cases demonstrated in its
   `cks1_attack.rb`.)
4. The logging subclass's two extra `[:value]` reads on main under encrypted jars come from the probe's own `mask` on
   the returned options Hash (item 1), not from Rails.

Checklist: (1) singleton methods/prepends: covered by items 2–3; (2) Hash subclasses with `[]`, `[]=`,
`symbolize_keys!`, `transform_keys!`: identical results; (3) implicit conversions: none added; (4) calls added on user
objects: none; skipped: the second and third `symbolize_keys!`; (5) no user result adopted; (6) mutation during
iteration: no iteration over user data added; (7) frozen Hashes raise the same FrozenError on the first
`symbolize_keys!` on both, and HashWithIndifferentAccess the same NoMethodError (it undefines `symbolize_keys!`); (8) load order unchanged, no new requires. Other parents: only `CookieJar` and
`AbstractCookieJar` subclasses include `ChainedCookieJars` in Rails, and code search finds one other includer, a spec helper in yaboiishere/rails_payment_system (0 stars,
last push 2025-11) that writes through a real CookieJar;
ActionCable's `TestCookieJar` is a HashWithIndifferentAccess with its own `signed`/`encrypted`, not a parent jar.

## Measurements

Benchmark scripts: [`cks1_jar_body.rb`](cks1_jar_body.rb) (one cookie write through a chained jar on a fresh request
of a minimal Rails app; body), [`cks1_body.rb`](cks1_body.rb) (whole requests with the cookie session store). Commands:
[`cks1_runs.sh`](cks1_runs.sh), each run's `commands.sh`.

### Per cookie write ([body/CKS1-jar](body/CKS1-jar), [body/CKS1-jar-zjit](body/CKS1-jar-zjit))

Callgrind instructions per call (A/A in brackets); objects per call:

| | interp 4.0.10 | YJIT 4.0.10 | ZJIT master | objects |
| --- | --- | --- | --- | --- |
| session cookie (encrypted) | 228,912 → 209,698, −8.4% [0.01%] | 163,322 → 146,755, −10.1% [0.03%] | 162,354 → 147,573, −9.1% [0.10%] | 79 → 77 (ZJIT 77 → 75) |
| `cookies.signed[]=` with options | 305,165 → 298,882, −2.1% [0.03%] | 216,425 → 211,041, −2.5% [0.18%] | 220,738 → 215,762, −2.3% [0.20%] | 122 → 120 |
| `cookies.permanent.signed[]=` | 216,354 → 208,507, −3.6% [0.06%] | 142,576 → 136,585, −4.2% [0.04%] | 150,198 → 144,121, −4.0% [0.17%] | 73 → 69 |

Every YJIT and ZJIT window JIT-flat. Objects from the stub run and the run's `objects-*.log` (some cells print "–"
because two base runs differ by 0.005 objects, rounding). The session-cookie row saves more than the others because
the micro passes 9 keys before normalization (8 session options plus value).

### Whole requests, minimal app ([body/CKS1](body/CKS1), [body/CKS1-zjit](body/CKS1-zjit))

Session write and signed cookie write per request (about 1.0–1.6 M instructions): interpreter session write −0.5%
(A/A 1.38%, no claim), signed −0.9% (A/A 0.43%); YJIT session −1.8% (A/A 1.26%), signed +0.2% (A/A 1.89%, no
claim); ZJIT session −0.9% (A/A 0.15%), signed −0.8% (A/A 1.01%, no claim). Base runs differ by up to 11 objects
(session IDs, CSRF tokens), so request objects are not claimed. Not in the body.

### Census blog, request level ([census](census))

`script/census` (allocations, A/A `cks1-ab`/`cks1-ab2`, head `cks1-ah`) and `script/cpu-census` (A/A
`cks1-cb`/`cks1-cb2`, head `cks1-ch`), 10 workloads, interpreter and YJIT, fixed heap, Ruby 4.0.10; labels archived in
[`census/blog-labels.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/cks1/census/blog-labels.tar.xz).

* Instructions, interpreter ([cpu-detail](census/cpu-detail.txt)): PATCH article (redirect) +0.25% (A/A +0.53%),
  GET article −0.28% (A/A −0.08%), GET article edit −0.62% (A/A −0.13%), POST comment −0.19% (A/A −0.08%); median
  +0.00% (A/A +0.07%, p90 |Δ| 0.53%). YJIT: 5 flat workloads, median −0.20% (A/A −0.09%). Nothing beyond the A/A at
  request level: the saved work is about 20k of 5.5–9.5M instructions per request.
* Sampled self instructions of `Hash#symbolize_keys!` per request ([symbolize-self](census/symbolize-self.txt)): about
  41–47k on base (both runs) and 19–28k on head in every session-writing workload, i.e. about halved, as the micro
  says.
* Allocations ([alloc-compare](census/alloc-compare.txt)): median +0.0 interpreted (A/A +0.0), −2.5 under YJIT (A/A
  +0.3); per-workload A/A up to ±27 objects, so not claimed.

### Wall time (`--wall 30`, [body/CKS1-jar-wall-zjit](body/CKS1-jar-wall-zjit))

ZJIT, Ruby master `0d399335b7`, thread CPU time per call with GC off, 30 rounds of fresh processes on one pinned
core, every window JIT-flat (90 processes):

| | main | branch | change [95%] | A/A [95%] |
| --- | ---: | ---: | --- | --- |
| session cookie (encrypted) | 15.49 µs | 14.33 µs | −7.8% [−9.0, −7.1] | −0.7% [−2.0, +1.0] |
| `cookies.signed[]=` with options | 21.58 µs | 20.98 µs | −2.7% [−3.9, −1.9] | −0.4% [−1.6, +0.3] |
| `cookies.permanent.signed[]=` | 14.72 µs | 14.12 µs | −3.7% [−4.9, −2.6] | +0.3% [−1.0, +1.0] |

The YJIT cohort stopped at round 7: a Lowrail `git pull --rebase` at 20:24 briefly checked out origin/main without
`bench/upstream/cks1/`, so the worker that started then had no script (empty `wall-r7-base.log`). The partial run was
dropped in e7abeed7 and not rerun once the item was held; YJIT stands on the Callgrind cells above.

## Exactness finding: user code during `commit` (thermos-sol, 2026-11-30, held)

thermos-sol on head `18cf5776de` (thread T-01a22e24-c1a8-72f0-b9cb-71f84f19b796): user code that runs during `commit`
can add String keys to the caller's options Hash after the first `symbolize_keys!`: the value's `as_json` (JSON
serializer), `marshal_dump`, a custom serializer, a default proc read in `expiry_options`, `name.to_s`; a key whose
`to_sym` returns a String stays a String too. Main's parent `[]=` symbolized them again, so they took effect; head
drops them. 44 of 70 rows of its fixed-time differential differ across the 10 chains; with `@parent_jar[name] =
options` restored all 70 match. Reproduced here ([`cks1_callback_repro.rb`](cks1_callback_repro.rb)): a value whose
`as_json` sets `opts["secure"] = true` and `opts["httponly"] = true` makes main withhold the signed cookie over HTTP
(secure), while head emits `c=…; path=/old` without `secure` or `httponly`.

opus (thread T-01a22e25-02ad-7455-bf4b-bb2009e46669, `cks1_callback.rb`, 6 cases) judges it outside the contract:
main's plain jar already drops a String key added during the write (a default proc that adds `"secure"` when
`handle_options` reads a missing key sends the cookie without `secure` on main), because `CookieJar#[]=` symbolizes
once before any later work; main's second pass on chained jars came from chaining, not a contract, and Symbol keys
added the same way behave identically on base and head. Its record text if accepted, as Exactness item 5: "User code
that runs during the write (a value's `as_json`/`marshal_dump`, a custom serializer, a default proc, `name.to_s`) and
adds String keys to the options Hash being written: main's chained jars symbolized them again in the parent jar, head
doesn't, which is what main's plain jar already did. Symbol keys added the same way behave identically."

No real application relying on it was found. The only fixes are a guard that re-symbolizes when a non-Symbol key
appears (DECISIONS rejects guards kept only for "exactly like before for any object") or the revert, which removes
the change. Decision (lead, 2026-11-30): held, boundary not accepted; reasons and reopen conditions in the item's note. Before that, held for the coordinator: accept this as outside the contract (then a merged body sentence goes to both
reviewers for one confirm, Astra runs once, and the item opens), or keep CKS1 as a parked idea.

## Ownership

2026-11-30: no open rails/rails PR or issue on `symbolize_keys`, the cookie jar's `[]=` or `AbstractCookieJar` (`gh
search prs/issues`, the GraphQL list of all 1,244 open PRs filtered to cookies.rb, cookie_store.rb and
core_ext/hash/keys.rb: #44988, #50007, #58937, #59051, #59086, #59177 touch cookies.rb, none changes `[]=`,
`set_cookie` or `symbolize_keys!`); `script/ownership CKS1` finds nothing.
