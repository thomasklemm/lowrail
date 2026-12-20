---
id: PUMA1
repo: puma/puma
fork: thomasklemm/puma
kind: perf
area: Puma::Response, str_headers and request_has_close?
reviewer: "nateberkopec (active maintainer on master)"
branch: thomasklemm/response-header-fast-path
head: "94c9e20c8d3ce210b9758e638848b3751320d4c9"
base: main
built_on: "d4b4645ff1"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Fast-paths exact String keys in Puma::Response#str_headers through a private frozen table of 47 standard lowercase non-special response headers, switches the miss case branches to string literals so CRuby emits opt_case_dispatch, replaces BANNED_HEADER_KEY regex matching for String keys with 'status' plus a 'rack.' prefix check guarded by leading 'r' byte 114 (falling back to BANNED_HEADER_KEY === key for non-String keys), and fast-paths exact 'keep-alive'/'close' strings in request_has_close? before and after downcase. Previous draft (dec33ec8d4, before removing casecmp? and restoring non-String BANNED_HEADER_KEY) measured on Ruby 4.0.10: str_headers_rack3_8_keepalive 11 -> 1 objs (-37.22% Ir, -37.4% YJIT wall), str_headers_rack3_8_close 14 -> 1 objs (-38.84% Ir, -37.4% YJIT wall), live loopback keepalive_get 52.20 -> 43.20 objs/req (-17.2%), close_get 66.21 -> 54.18 objs/req (-18.2%)."
evidence: [bench/upstream/puma1/2026-12-19, bench/upstream/puma-census/2026-12-19]
rank:
risky: false
pr:
state: held
note: "2026-12-20 (HELD, NOT pushed or opened upstream): puma/puma/AGENTS.md restricts AI agents from opening PRs unless the user is listed in .github/APPROVED_CONTRIBUTORS (thomasklemm is not) and only for issues labeled ready, and requires '_This is AI-assisted. Model: <model name>_' at the top of every drafted/posted PR, issue or comment. Per docs/DECISIONS.md (restrictive AI policies), PUMA1 stays held locally. Both bugs found in adversarial review of c9fa16187a were fixed locally on 94c9e20c8d (NOT pushed): (1) restored BANNED_HEADER_KEY === key for non-String keys (previously :status, :STATUS, and to_str objects bypassed when 'status'), (2) replaced casecmp? in request_has_close? with == before and after downcase (eliminating +34% to +194% YJIT worst-case regressions on Keep-Alive/KEEP-ALIVE/upgrade/keep-alive, gzip and the U+017F 'clo\\u017fe' mismatch), plus regression tests and dropped assert_same nit. Verification on 94c9e20c8d: puma1_diff_probe.rb (580 lines) identical vs main d4b4645ff1 in interp and --yjit; 8 Puma test files 461 runs, 2,004 assertions, 0 failures, 0 errors, 1 skip. Benchmarks in bench/upstream/puma1/2026-12-19 are from pre-fix dec33ec8d4; rerun before any manual human submission."
ownership: {date: 2026-12-19, checked: ["open PRs on puma/puma via gh pr list --state open --limit 15", "puma/puma AGENTS.md and .github/APPROVED_CONTRIBUTORS (2026-12-20)"], hits: ["0 open perf PRs on puma/puma; nateberkopec actively merging small request-path wins on main (most recently #4450 on 2026-12-16)", "POLICY BLOCKER: thomasklemm is not in puma/puma .github/APPROVED_CONTRIBUTORS or governance/MAINTAINERS"]}
passes:
  - {reviewer: thermos, head: "c9fa16187a1a9227692db74043e4856c03316cba", date: 2026-12-20, verdict: changes, open: "POLICY BLOCKER (AGENTS.md + APPROVED_CONTRIBUTORS); :status/:STATUS/to_str bypass; request_has_close? casecmp? regressions + U+017F mismatch; missing regression tests — all code bugs fixed locally on 94c9e20c8d, not pushed"}
---

# Fast-path standard response headers and Connection checks in Puma::Response

`Puma::Response#str_headers` ran `illegal_header_key?`, `k.downcase`, five sequential `String#===` checks, and `BANNED_HEADER_KEY` (`Regexp#===`) on every response header, even though Rack 3 apps emit lowercase standard header names. `request_has_close?` also called `conn.downcase` (and `split(",")` on `close`) on every HTTP/1.1 request.

This looks up exact `String` keys in a private frozen table of 47 standard lowercase non-special response headers first, skipping key validation, `downcase`, and the special-header `case` on hits. On misses, literal string `when` branches compile to `opt_case_dispatch`, and `BANNED_HEADER_KEY` is replaced with `"status"` plus a `"rack."` prefix check (reusing the `is_str` check so non-`String` keys such as `Symbol` stay supported). `request_has_close?` fast-paths exact `"keep-alive"` and `"close"` strings via `==` before `casecmp?`.

Ruby 4.0.10 (10-round YJIT wall CPU, JIT-flat in all 30 processes; Callgrind instructions, A/A within ±0.08%; objects per call):

| | Time before | Time after | Change | Ir change | Objects |
| --- | ---: | ---: | ---: | ---: | ---: |
| `str_headers` (8 Rack 3 lowercase, keep-alive) | 8.72 µs | 5.46 µs | −37.4% | −37.2% | 11 → 1 |
| `str_headers` (8 Rack 3 lowercase, close) | 9.26 µs | 5.81 µs | −37.4% | −38.8% | 14 → 1 |
| `str_headers` (8 Title-Case, keep-alive) | 8.67 µs | 7.58 µs | −12.2% | −10.9% | 11 → 9 |
| `str_headers` (8 custom lowercase, keep-alive) | 7.99 µs | 7.02 µs | −11.8% | −11.3% | 11 → 9 |
| `request_has_close?` (`keep-alive`) | 0.21 µs | 0.08 µs | −61.7% | −25.4% | 1 → 0 |
| `request_has_close?` (`close`) | 0.52 µs | 0.12 µs | −76.4% | −56.5% | 4 → 0 |

Against a minimal 6-header Rack 3 app over loopback HTTP/1.1, Puma allocations per request drop from 52.2 to 43.2 on keep-alive GETs and from 66.2 to 54.2 on `Connection: close` GETs.
