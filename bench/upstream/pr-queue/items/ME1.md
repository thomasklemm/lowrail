---
id: ME1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Support, MessageEncryptor
reviewer: "amatsuda (merged #59430 and opened #59086)"
branch: thomasklemm/message-encryptor-keyed-ciphers
head: "8dcb82c1e4205893bed011f549fed7e7114f1d9e"
base: main
built_on: "e2123ef5d6"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Mirrors #59430 (MessageVerifier) for MessageEncryptor: computes encoded IV and auth tag lengths from the cipher already created in #initialize, duplicates per-instance keyed encrypt/decrypt cipher templates when unfrozen, and builds the decrypt cipher only after extract_parts and the auth tag length check pass. On Ruby 4.0.10: reused encrypt_and_sign (aes-256-gcm) -10.90% Ir / -15.8% YJIT (16 -> 16 objs), decrypt_and_verify (aes-256-gcm) -7.14% Ir / -17.6% YJIT (30 -> 30 objs), encrypt_and_sign (aes-256-cbc) -6.37% Ir / -11.3% YJIT (20 -> 20 objs), decrypt_and_verify (aes-256-cbc) -4.87% Ir / -11.7% YJIT (42 -> 42 objs), invalid format (aes-256-gcm) -20.41% Ir / -35.7% YJIT (10 -> 8 objs). One-use paths (matching #59430's trade-off): new + 1 decrypt_and_verify -2.65% Ir / +1.0% YJIT (40 -> 40 objs, A/A +2.2%); new + 1 decrypt + 1 encrypt +1.53% Ir / +5.0% YJIT (56 -> 58 objs). Current cookies.rb read+write is 146 -> 145 objs (A/A failed in both Callgrind -11.54% and YJIT wall +4.7%, no claim); pairs directly with open #59086 (caching cookie jar encryptors across requests)."
evidence: [bench/upstream/me1/2026-12-19]
rank:
risky: false
pr:
state: built
note: "2026-12-19 (built on main e2123ef5d6, head 8dcb82c1e4, NOT pushed): chose Option 1a (exact #59430-style freeze/dup idiom, no extra first-call state flag). #freeze is idempotent and clears @encrypt_cipher/@decrypt_cipher so frozen/Ractor-shared instances build a fresh cipher per call; #initialize_dup clears them so copies stay isolated; short secrets still raise on encrypt/decrypt rather than #initialize. Verification: me1_diff_probe.rb (64 lines across aes-256-gcm/aes-256-cbc, url_safe true/false, malformed, bad key, rotation, dup, freeze, short secret) identical vs main; 8-thread x 1000 stress test STRESS_OK; message_encryptor_test.rb 24 runs / 69 assertions / 0 failures / 0 errors, message_verifier_test.rb 18 runs / 147 assertions / 0 failures / 0 errors, cookies_test.rb (with msgpack) 155 runs / 354 assertions / 0 failures / 0 errors. Measurements on Ruby 4.0.10, Intel(R) Xeon(R) CPU @ 2.00GHz (bench/upstream/me1/2026-12-19): YJIT wall via script/upstream-bench --modes \"\" --warmup 1000 --wall 4 --wall-mode yjit --wall-windows 15 --wall-ms 20 (JIT-flat in all 12 processes; fewer than 10 rounds so formal body timing still needs a1.xxlarge + ZJIT pass before opening); Callgrind Ir via system valgrind-3.22.0 with --collect-atstart=no --toggle-collect=rb_ary_cycle (sourceware.org unreachable in sandbox; startup brk_overflow_warning=true recorded per row). Results (objs / Callgrind Ir / YJIT CPU median): encrypt_and_sign gcm 16->16 / 35,512,35,500->31,637 (-10.90%, A/A -0.033%) / 7.57->6.33 us (-15.8% [-17.4%, -14.1%], A/A -0.4%); decrypt_and_verify gcm 30->30 / 52,898,52,863->49,105 (-7.14%, A/A -0.066%) / 8.91->7.28 us (-17.6% [-18.3%, -16.5%], A/A +2.4%); encrypt_and_sign cbc 20->20 / 58,117,58,062->54,390 (-6.37%, A/A -0.094%) / 12.95->11.36 us (-11.3% [-15.4%, -10.7%], A/A +0.2%); decrypt_and_verify cbc 42->42 / 88,903,88,913->84,576 (-4.87%, A/A +0.011%) / 17.34->15.22 us (-11.7% [-13.3%, -10.1%], A/A -0.3%); new + 1 decrypt gcm 40->40 / 71,466,71,427->69,551 (-2.65%, A/A -0.054%) / 13.48->13.51 us (+1.0% [+0.2%, +1.0%], A/A +2.2%); new + 1 decrypt + 1 encrypt gcm 56->58 / 105,669,105,727->107,319 (+1.53%, A/A +0.055%) / 23.09->24.11 us (+5.0% [+4.2%, +5.7%], A/A +2.1%); invalid format gcm 10->8 / 26,360,26,390->20,992 (-20.41%, A/A +0.114%) / 4.40->2.81 us (-35.7% [-36.5%, -35.3%], A/A +0.7%); cookie jar read+write 146->145 / 356,813,317,882->329,461 (A/A -11.54%, no claim) / 76.44->76.68 us (A/A +4.7%, no claim). Still needs reviewer pass, a1.xxlarge YJIT/ZJIT timing, and Thomas approval before pushing/opening."
ownership: {date: 2026-12-19, checked: ["open and closed PRs on rails/rails touching message_encryptor.rb, EncryptedKeyRotatingCookieJar, cipher keying, key_len"], hits: ["rails/rails#59086 (amatsuda, open) caches cookie jar verifiers/encryptors in cookies.rb; complementary", "rails/rails#60004 (6temes, open) rejects non-String messages; no overlap", "rails/rails#59430 (czj, merged 2026-10-30) is the MessageVerifier HMAC counterpart"]}
passes: []
---

# Reuse keyed OpenSSL ciphers and encoded IV length in MessageEncryptor

`MessageEncryptor` opened a fresh `OpenSSL::Cipher` and set its mode and key on every `encrypt` and `decrypt` call, and opened another cipher on the first `decrypt` just to read `iv_len`. It also opened the decrypt cipher before parsing the message, paying for that work on malformed messages and rotation misses.

Following `MessageVerifier`'s pattern from #59430, this computes the encoded IV and auth tag lengths from the cipher already built in `#initialize`, keeps per-instance keyed encrypt and decrypt cipher templates duplicated per call when unfrozen, and opens the decrypt cipher only after `extract_parts` and the auth tag length check pass. `#freeze` is idempotent and clears the cached ciphers so frozen and Ractor-shared instances keep building a fresh cipher per call, and `#initialize_dup` clears them so copies stay isolated.
