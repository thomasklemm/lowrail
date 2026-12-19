---
id: PUMA1
repo: puma/puma
fork: thomasklemm/puma
kind: perf
area: Puma::Response, str_headers and request_has_close?
reviewer: "nateberkopec (active maintainer on master)"
branch: thomasklemm/response-header-fast-path
head: "dec33ec8d49623260ad6a7703d4aca4def6160db"
base: master
built_on: "d4b4645ff1"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Fast-paths exact String keys in Puma::Response#str_headers through a private frozen table of 47 standard lowercase non-special response headers, switches the miss case branches to string literals so CRuby emits opt_case_dispatch, replaces BANNED_HEADER_KEY regex matching with 'status' plus a 'rack.' prefix check guarded by reused is_str and getbyte(0) == 114, and fast-paths exact 'keep-alive'/'close' strings in request_has_close? via == then casecmp?. Ruby 4.0.10, Intel(R) Xeon(R) CPU @ 2.00GHz: str_headers_rack3_8_keepalive 11 -> 1 objs (-10), -37.22% Ir (A/A +0.081%), -37.4% YJIT wall (10 rounds, A/A -0.1%), -38.8% interp wall (10 rounds, A/A -0.5%); str_headers_rack3_8_close 14 -> 1 objs (-13), -38.84% Ir (A/A -0.081%), -37.4% YJIT wall (A/A -0.2%), -40.6% interp wall (A/A +0.0%); str_headers_rack2_8_uppercase 11 -> 9 objs (-2), -10.89% Ir (A/A +0.028%), -12.2% YJIT wall (A/A -0.4%), -10.7% interp wall (A/A -0.3%); str_headers_custom_8_lowercase 11 -> 9 objs (-2), -11.27% Ir (A/A -0.002%), -11.8% YJIT wall (A/A -0.0%), -10.0% interp wall (A/A -1.3% excludes 0, no claim); request_has_close_keepalive 1 -> 0 objs (-1), -25.38% Ir (A/A 0.000%), -61.7% YJIT wall (A/A -0.2%), -34.8% interp wall (A/A -0.1%); request_has_close_close 4 -> 0 objs (-4), -56.52% Ir (A/A -0.035%), -76.4% YJIT wall (A/A +0.1%), -67.7% interp wall (A/A +0.8%). Live loopback Puma 8.2.0 (6-header zero-alloc Rack 3 app): keepalive_get 52.20 -> 43.20 objs/req (-9.00, -17.2%), close_get 66.21 -> 54.18 objs/req (-12.03, -18.2%)."
evidence: [bench/upstream/puma1/2026-12-19, bench/upstream/puma-census/2026-12-19]
rank:
risky: false
pr:
state: built
note: "2026-12-19 (built on puma/puma master d4b4645ff1, head dec33ec8d4, NOT pushed): initial drafts regressed uppercase/custom misses and keep-alive under YJIT (+25.6%/+27.0% without opt_case_dispatch, +12.7% with bare casecmp?, then +7.3%/+7.7% from duplicate key.instance_of?(::String)); redesigned with literal when branches (opt_case_dispatch verified in disasm), == before casecmp?, and reused is_str so every case wins. Differential probe puma1_diff_probe.rb (580 lines: all 47 standard headers x 8 variants incl. String subclass #to_s/#downcase overrides and UTF-16LE, special/banned/illegal keys and values, :sym, UTF-16BE rack.foo/status, protocol/method/status matrix, 20 request_has_close? cases) matched master 100% in interp and --yjit (normalizing anonymous class object hex pointers). The probe caught a Symbol getbyte bug in an intermediate draft, fixed by (!is_str || key.getbyte(0) == 114). 8 Puma test files (test_response_header, test_persistent, test_puma_server, test_puma_server_hijack, test_request_single, test_http11, test_http10, test_iobuffer): 460 runs, 2,041 assertions, 0 failures, 0 errors, 1 skip. Callgrind Ir uses system valgrind-3.22.0 with --collect-atstart=no --toggle-collect=rb_ary_cycle (sourceware.org unreachable in sandbox; brk_overflow_warning=true recorded per row in callgrind-interp.jsonl; n=500, A/A within +-0.081% on all 6 cases). 10-round YJIT wall benchmark is JIT-flat in all 30 processes and all 6 A/A intervals contain 0. 10-round interp wall has 5 passing A/A claims and 1 excluded A/A (str_headers_custom_8_lowercase A/A -1.3% [-2.4%, -0.2%]). Objects identical across base/cand/base2 (objects-interp-{base,cand,base2}.txt). Still needs reviewer pass and Thomas approval before creating fork/pushing/opening."
ownership: {date: 2026-12-19, checked: ["open PRs on puma/puma via gh pr list --state open --limit 15"], hits: ["0 open perf PRs on puma/puma; nateberkopec actively merging small request-path wins on master (most recently #4450 on 2026-12-16)"]}
passes: []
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
