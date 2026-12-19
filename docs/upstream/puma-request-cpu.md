# Puma Request-Path CPU & Allocation Census (`PUMA` bet)

Lowrail's Rails request censuses run through `rack-test`, so Puma's HTTP parsing, Rack `env` setup, and response serialization never appeared in them (`docs/upstream/gem-request-census-2.md`). This bet profiles a real `Puma::Server` over loopback TCP sockets on Ruby 4.0.10 to find exact, low-risk per-request wins across Rails apps running on Puma.

## Setup & Methodology

- **Target:** `puma/puma` master `d4b4645ff1` (Puma 8.2.0), native `ext/puma_http11` built on Ruby 4.0.10 with OpenSSL 3.x enabled, `nio4r` 2.7.5.
- **Runtime:** `ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]`, interpreter and YJIT, Intel(R) Xeon(R) CPU @ 2.00GHz.
- **Server:** `Puma::Server` (`min_threads: 1, max_threads: 1`, ephemeral loopback TCP port) serving a zero-allocation Rails-shaped Rack 3 app returning a pre-allocated `[200, HEADERS_6, [BODY_2KB]]` (`content-type`, `x-frame-options`, `x-content-type-options`, `etag`, `cache-control`, `set-cookie`, 2 KB body) so measured work comes from Puma alone.
- **Client:** Forked child process sending HTTP/1.1 requests with realistic browser/proxy headers over `TCPSocket` (`TCP_NODELAY`), recycling keep-alive sockets every 500 requests (below Puma's keep-alive limit) so parent-process `ObjectSpace` and `StackProf` (`mode: :cpu, interval: 50`) measure only the server process.
- **Raw data:** [`bench/upstream/puma-census/2026-12-19/`](../../bench/upstream/puma-census/2026-12-19/).

## Baseline Census Summary

| Workload | Requests (CPU / allocs) | Objects / req | Interp req/s (µs/req) | YJIT req/s (µs/req) | StackProf samples (interp / YJIT) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `keepalive_get` | 5,000 / 200 | 52.20 | 3,215.7 (311.0 µs) | 4,196.5 (238.3 µs) | 360 / 272 |
| `close_get` | 1,000 / 100 | 66.21 | 1,853.6 (539.5 µs) | 2,638.7 (379.0 µs) | 88 / 65 |
| `keepalive_post` (256B JSON) | 2,000 / 200 | 54.18 | 2,567.7 (389.5 µs) | 3,756.3 (266.2 µs) | 170 / 122 |

### Top Allocation Sites (`keepalive_get`: 52.20 objs/req)

| Objects / req | Site | Class | Cause |
| ---: | --- | --- | --- |
| 16.00 | `lib/puma/client.rb:377` | `String` | HTTP/1.1 parser output header/target strings (17.00 on POST) |
| 6.00 | `lib/puma/response.rb:607` | `String` | `key = k.downcase` per response header in `str_headers` |
| 4.00 | `lib/puma/server.rb:212` | `Socket::Option` (2), `String` (2) | `closed_socket?` calling `getsockopt(IPPROTO_TCP, TCP_INFO)` twice per request |
| 2.00 | `lib/puma/io_buffer.rb:29` | `String` | `IOBuffer#read_and_reset` |
| 2.00 | `lib/puma/client_env.rb:146` | `Method` (1), `Proc` (1) | `@env[HIJACK] = method(:full_hijack).to_proc` |
| 2.00 | `lib/puma/response.rb:86-87` | `Proc` (2) | `puma.mark_as_io_bound` and `puma.connection_closed?` lambdas |
| 2.00 | `lib/puma/client_env.rb:92-93` | `String` (2) | `SERVER_NAME` / `SERVER_PORT` host slices |
| 2.00 | `lib/puma/client_env.rb:202-203` | `Array` (2) | `rack.after_reply` and `rack.response_finished` arrays |
| 1.00 | `lib/puma/response.rb:537` | `String` | `request_has_close?` calling `conn.downcase` (`close_get` adds 1 `Array` + 2 `String` at `:538`) |
| 1.00 | `lib/puma/response.rb:196` | `Array` | `body = array_body.compact` |
| 1.00 | `lib/puma/response.rb:476` | `Array` | `[remaining, truncated]` private return tuple |
| 1.00 | `lib/puma/response.rb:557` | `Hash` | `resp_info = {}` |
| 1.00 | `lib/puma/response.rb:261` | `String` | `content_length.to_s` |
| 1.00 | `lib/puma/client.rb:202` | `Hash` | `@env = @proto_env.dup` |
| 1.00 | `lib/puma/reactor.rb:162` | `NIO::Monitor` | Reactor registration per keep-alive turn |

`close_get` adds `4.00 Array/req` at `lib/puma/server.rb:392` (`IO.select`) plus per-connection `Puma::Client` / `IOBuffer` / `HttpParser` / `TCPSocket` allocations. `keepalive_post` adds `1.00 StringIO/req` at `lib/puma/client.rb:654`.

### Top Non-Syscall CPU Frames (`keepalive_get`)

- **Interpreter (360 samples):** `NIO::Selector#select` 13.9% self (45.3% total), `__read_nonblock` 13.9%, `__write_nonblock` 11.7%, `NIO::Selector#wakeup` 5.8%, `Puma::HttpParser#execute` 5.0%, `BasicSocket#getsockopt` **3.1%**, `Puma::Response#str_headers` **2.8% self (6.9% total)**, `StringIO#write` 2.5%, `Puma::ClientEnv#req_env_post_parse` **1.9% self (4.7% total)**, `Puma::ClientEnv#normalize_env` **1.7% self (2.8% total)**, `Hash#each` 1.7% self (8.1% total), `RubyVM::FrozenCore.lambda` 1.7%.
- **YJIT (272 samples):** `NIO::Selector#select` 16.5% self (42.3% total), `__read_nonblock` 10.3%, `__write_nonblock` 9.6%, `NIO::Selector#wakeup` 6.2%, `BasicSocket#getsockopt` **4.4%**, `Hash#each` **3.3% self (11.4% total)**, `StringIO#write` 3.3% + 2.2%, `Puma::HttpParser#execute` 2.9%, `Regexp#===` 2.6%, `Puma::ClientEnv#normalize_env` 1.5% self (3.7% total), `Puma::Response#str_headers` 0.7% self (**10.3% total**), `Puma::ClientEnv#req_env_post_parse` 0.4% self (4.0% total).

## Ranked Leads

1. **`PUMA1` (built, local only — [`PUMA1.md`](../../bench/upstream/pr-queue/items/PUMA1.md)):** `Puma::Response#str_headers` fast-paths exact `String` keys via a private frozen table of 47 standard lowercase non-special response headers, compiles special-header `case` branches with string literals (`opt_case_dispatch`), replaces `BANNED_HEADER_KEY` regex dispatch with `"status"` + `(!is_str || key.getbyte(0) == 114) && key.start_with?("rack.")`, and fast-paths exact `"keep-alive"` / `"close"` strings in `request_has_close?` via `==` then `casecmp?`.
   - Verified on Ruby 4.0.10: `str_headers_rack3_8_keepalive` 11 → 1 objs, −37.22% Callgrind Ir (A/A +0.081%), −37.4% YJIT wall (10 rounds, A/A −0.1%), −38.8% interp wall; `str_headers_rack3_8_close` 14 → 1 objs, −38.84% Ir, −37.4% YJIT wall, −40.6% interp wall; `str_headers_rack2_8_uppercase` 11 → 9 objs, −10.89% Ir, −12.2% YJIT wall; `str_headers_custom_8_lowercase` 11 → 9 objs, −11.27% Ir, −11.8% YJIT wall; `request_has_close_keepalive` 1 → 0 objs, −25.38% Ir, −61.7% YJIT wall; `request_has_close_close` 4 → 0 objs, −56.52% Ir, −76.4% YJIT wall.
   - Live loopback end-to-end allocations drop from **52.20 → 43.20 objs/req** (−9.00/req, −17.2%) on `keepalive_get` and **66.21 → 54.18 objs/req** (−12.03/req, −18.2%) on `close_get`.
2. **`PUMA2` (next lead, unbuilt):** Cache per-thread `puma.mark_as_io_bound` on `ProcessorThread` and per-client `rack.hijack` (`-> { full_hijack }`, removing `Method` + `Proc`) / `puma.connection_closed?` Procs (−4 objs/req on keep-alive, −2 on close; ~1.5–2.5% CPU in `lambda`/`Kernel#method`).
3. **`PUMA3` (inventoried lead):** Track whether the HTTP parser saw any underscore header and skip `ClientEnv#req_env_post_parse`'s full `@env.each` scan when none appeared (4.0–4.7% CPU; requires CRuby C and JRuby Java parser parity).
4. **`PUMA4` (semantic boundary):** `Server#closed_socket?` is called twice per request (4 objs/req — 2 `Socket::Option` + 2 `String` — and 3.1–4.4% CPU in `getsockopt`). Both calls guard distinct disconnect windows (pre-app and post-app before writing), so deduplication would change behavior for slow apps; a zero-allocation `getsockopt` option buffer would live in Ruby stdlib or a C helper.
5. **`PUMA5` (inventoried lead):** `IOBuffer#read_and_reset` (`2 String/req` at `lib/puma/io_buffer.rb:29`), `body = array_body.compact` (`1 Array/req` when no `nil` element is present), and `[remaining, truncated]` private return tuple (`1 Array/req`).
