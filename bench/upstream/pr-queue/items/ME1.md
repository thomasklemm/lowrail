---
id: ME1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Support, MessageEncryptor
reviewer: "amatsuda (merged #59430 and opened #59086)"
branch: thomasklemm/message-encryptor-keyed-ciphers
head: "ee3034237934c5f6f9421bf01e75f03a71cc5b18"
base: main
built_on: "544db9a9ab"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Mirrors #59430 (MessageVerifier) for MessageEncryptor: computes encoded IV and auth tag lengths from the cipher already created in #initialize (plain attr_readers), duplicates per-instance keyed encrypt/decrypt cipher templates when unfrozen, builds the decrypt cipher only after extract_parts and the auth tag length check pass, and clears cached ciphers in #freeze and #initialize_copy (covering dup, clone, and clone(freeze: true)). On Ruby 4.0.10, 10-round YJIT wall CPU (all 30 processes JIT-flat, all 9 A/As contain 0): encrypt_and_sign (aes-256-gcm) 7.75 -> 6.59 us (-14.8%, A/A -0.4%, 16 -> 16 objs), decrypt_and_verify (aes-256-gcm) 9.11 -> 7.51 us (-18.3%, A/A -1.2%, 30 -> 30 objs), encrypt_and_sign (aes-256-cbc) 13.17 -> 11.61 us (-12.3%, A/A -0.2%, 20 -> 20 objs), decrypt_and_verify (aes-256-cbc) 17.91 -> 15.92 us (-12.2%, A/A -1.8%, 42 -> 42 objs), invalid format (aes-256-gcm) 4.53 -> 2.87 us (-37.1%, A/A -0.0%, 10 -> 8 objs). One-use trade-off (matching #59430): new + 1 encrypt_and_sign 10.42 -> 11.88 us (+14.5%, A/A -0.2%, 24 -> 26 objs); new + 1 decrypt + 1 encrypt 23.54 -> 24.54 us (+4.1%, A/A +0.3%, 56 -> 58 objs). Within noise: new + 1 decrypt_and_verify (-2.6% [-4.0%, +1.5%], 40 -> 40 objs) and current cookie jar read + write (+2.0% [-0.2%, +6.4%], 143/146 -> 142 objs). Pairs with open #59086."
evidence: [bench/upstream/me1/2026-12-20/wall-yjit, bench/upstream/me1/2026-12-19]
rank:
risky: false
pr: 60778
state: merged
note: "2026-12-20 (rebased onto main 544db9a9ab, head ee30342379): addressed all review nits from 085db1e70b — removed redundant length_of_encoded_iv / length_of_encoded_auth_tag calls in #freeze and replaced lazy ||= methods with private attr_readers, renamed two non-falsifiable dup/clone tests accurately, fixed dangling 'them' -> 'messages' in Ractor test, tightened commit message ('malformed messages', 'freeze/dup pattern', noted one-use trade-off). Verification on ee30342379: me1_diff_probe.rb (incl. clone, clone(freeze: true), and 8-thread x 1000 stress STRESS_OK) identical vs main 544db9a9ab in interp and --yjit; message_encryptor_test.rb + message_verifier_test.rb 44 runs / 238 assertions / 0F / 0E; cookies_test.rb 155 runs / 354 assertions / 0F / 0E. 2026-12-20 10-round YJIT wall benchmark (Ruby 4.0.10, Intel Xeon @ 2.00GHz, core 1, bench/upstream/me1/2026-12-20/wall-yjit): JIT-flat in all 30 processes, all 9 A/As contain 0; 7 claimed rows exclude 0, 2 rows within noise (new + 1 decrypt_and_verify and cookie jar read+write)."
ownership: {date: 2026-12-20, checked: ["open PRs naming initialize, freeze, initialize_copy, encrypt, decrypt, length_of_encoded_iv, length_of_encoded_auth_tag, new_cipher, encrypt_cipher, decrypt_cipher that change activesupport/lib/active_support/message_encryptor.rb"], hits: ["names decrypt, changes its file (8 open PRs name it): rails/rails#60004 (PR, open, 6temes): Treat non-String messages as invalid in MessageVerifier and MessageEncryptor"]}
passes:
  - {reviewer: thermos, head: "085db1e70b4581dce4f14b69be8a7286012f433e", date: 2026-12-20, verdict: nits, open: "no must-fix code bugs; nits (attr_reader cleanup, test names, dangling pronoun, commit message, body trade-off & #59086 link) applied on ee30342379"}
  - {reviewer: thermos, head: "ee3034237934c5f6f9421bf01e75f03a71cc5b18", date: 2026-12-20, verdict: approve, open: "code, tests, commit message, body & 2026-12-20 numbers verified"}
  - {reviewer: thomas, head: "ee3034237934c5f6f9421bf01e75f03a71cc5b18", date: 2026-12-20, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-20"}
---

# Reuse keyed OpenSSL ciphers and encoded IV length in MessageEncryptor

`MessageEncryptor` opened a fresh `OpenSSL::Cipher` and keyed it on every `encrypt` and `decrypt`, opened another on the first `decrypt` to read `iv_len`, and opened the decrypt cipher before checking message format or auth tag length.

Following `MessageVerifier` (#59430), this computes the encoded IV and auth tag lengths from the cipher built in `#initialize`, duplicates per-instance keyed cipher templates when unfrozen, and builds the decrypt cipher only after `extract_parts` and the auth tag length check pass. `#freeze` clears the cached ciphers for frozen and Ractor-shared instances, and `#initialize_copy` clears them on `dup` and `clone`. Single-use encryptors build an extra template cipher when encrypting; #59086 caches cookie jar encryptors across requests.

Time and allocated objects per call (YJIT, Ruby 4.0.10):

| | Before | After | Change | Objects |
| --- | ---: | ---: | ---: | ---: |
| `encrypt_and_sign` (`aes-256-gcm`) | 7.75 µs | 6.59 µs | −14.8% | 16 → 16 |
| `decrypt_and_verify` (`aes-256-gcm`) | 9.11 µs | 7.51 µs | −18.3% | 30 → 30 |
| `encrypt_and_sign` (`aes-256-cbc`) | 13.17 µs | 11.61 µs | −12.3% | 20 → 20 |
| `decrypt_and_verify` (`aes-256-cbc`) | 17.91 µs | 15.92 µs | −12.2% | 42 → 42 |
| `decrypt_and_verify` invalid format (`aes-256-gcm`) | 4.53 µs | 2.87 µs | −37.1% | 10 → 8 |
| `new` + `encrypt_and_sign` (`aes-256-gcm`) | 10.42 µs | 11.88 µs | +14.5% | 24 → 26 |
| `new` + `decrypt_and_verify` + `encrypt_and_sign` (`aes-256-gcm`) | 23.54 µs | 24.54 µs | +4.1% | 56 → 58 |
