# MEC1: the callers in the stack were not the hot methods

**Park at pricing (2026-12-19).** The small helper control loses on both YJIT builds. Even a success-only inline control projects to 0.008–0.027% of a rendered blog article. Setup costs much more and already has an owner. No Rails branch, review, differential, suites or upstream action.

The [census 14 matcher](../census14/clusters.rb) sums `MessageEncryptor.` and `MessageEncryptor#` **self** instructions, including C work charged to the nearest Ruby frame. It excludes `Rotator` and both cookie jars. The [stack report](../../../docs/upstream/data/rails-main-census-14/callers/blog-PATCH-article-redirect-.txt) is a different run of one PATCH. [callers.rb](../census12/callers.rb) removes the matching frames and prints the **caller**. Thus 47% of those samples were *under* the rotator and 21% *under* commit. Neither number prices the named method.

The full interpreter mean was 0.554% (twin 0.539%), YJIT 0.841% (twin 0.747%, different flat sets). [cluster.rb](cluster.rb) recovers 0.442 and 0.568 percentage points respectively from the [retained labels](../../../docs/upstream/data/rails-main-census-14/labels), which omit small rows below 5,000 Ir. `new_cipher` and `key_len` alone account for 0.216 and 0.385 points. Both construct OpenSSL ciphers. The remainder includes initialization, splitting, joining, encryption and decryption. Comparing 31 flat YJIT cases with 71 interpreter cases does not establish a JIT regression.

## One decrypt and one encrypt on 60 of 71 workloads

[count.rb](count.rb), two calls after three warmups per workload, Rails `e2123ef5d684c70f315688b3634c5d1ef99f3b82`, Ruby 4.0.10. Each cell counts workloads with exactly one operation per request in both passes. The other workloads did none. Jobs and mailers stay in the denominator.

| App | Workloads | Session read + write | Signed verify | Signed generate | CSRF fetch + store in session |
| --- | ---: | ---: | ---: | ---: | ---: |
| Generated blog | 10 | 6 | 0 | 0 | 4 |
| Writebook | 8 | 6 | 7 | 7 | 6 |
| CodeTriage | 7 | 6 | 0 | 0 | 4 |
| PingCRM | 8 | 8 | 0 | 0 | 8 |
| Redprints CFP | 8 | 7 | 7 | 0 | 7 |
| React starter kit | 8 | 7 | 7 | 0 | 7 |
| Casa | 10 | 9 | 0 | 0 | 7 |
| Hackatime | 12 | 11 | 0 | 0 | 9 |

All encrypted cookies were sessions. Signed tokens use MessageVerifier, with no fallbacks. None of these apps used a separate CSRF cookie. The generated 8.1 blog's first HTML GET only encrypts, the next reads and writes, and the JSON actions do neither. With the 8.2 generator's `:header_only` CSRF setting on that same blog, both GETs do neither; the first redirecting PATCH writes and the next reads and writes.

The default jar builds a GCM primary **and a CBC fallback** even with zero app rotations. CodeTriage adds an old SHA1-derived GCM key and uses `:hybrid`; its six reads see two fallbacks. No census read tried a second key. Removing the legacy signed salt in the blog control leaves zero fallbacks and the same operation counts. Replaying an old GCM session with CodeTriage's configuration instead makes two decrypt attempts and two encryptions: an immediate upgrade in `parse`, then the session commit. This is a migration cost, not the common path.

The session value compared equal to a deep copy of the parsed value on 56 then 57 writes (Casa GET supervisors differed). Skipping commit would change observable Set-Cookie behavior, including fresh ciphertext, expiry and upgrades. Equality before serialization also cannot stand in for a custom serializer. Writebook reissues its signed token separately.

## Most of the jar cost survives any rotator edit

Mean Callgrind instructions / absolute A/A spread, rounded. The page is a real production SQLite blog GET with article and comments rendered. The pair is a separate replay of one session read and unchanged write through fresh Rails jars with a 336-byte cookie. It includes jar construction and excludes Rack header processing. These are costs, not measured request savings.

| Ruby | Mode | GET article | Default pair | GCM calls | Rotator wrapper | Inline saving |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 4.0.10 | interpreter | 8,815,144 / 16,680 | 273,013 / 206 | 30,107 / 21 | 5,249 / 6 | 1,133 / 0 |
| | YJIT | 5,017,966 / 518 | 193,394 / 31 | 26,924 / 23 | 4,473 / 1 | 755 / 0 |
| | ZJIT | 7,070,637 / 5,628 | 238,811 / 408 | 27,363 / 22 | 5,546 / 6 | 1,388 / 2 |
| master | interpreter | 9,047,728 / 1,184 | 289,808 / 118 | 31,239 / 77 | 6,073 / 0 | 1,307 / 0 |
| | YJIT | 5,078,889 / 16,171 | 200,016 / 156 | 27,082 / 1 | 4,718 / 0 | 404 / 0 |
| | ZJIT | 5,007,508 / 7,612 | 204,159 / 261 | 27,132 / 23 | 8,147 / 6 | 1,366 / 2 |

[Full prices](pricing.tsv) include zero fallbacks (`none`), the built-in fallback (`default`), two (`codetriage`), an old key hit (`rotated`) and a signed read. On 4.0.10 YJIT the four pair costs are 156,206, 193,394, 211,298 and 320,604 Ir. Default setup above an empty jar costs 57,941, first serializer selection 1,494 and the added write 61,807. The GCM column adds two standalone OpenSSL operations on the same payload length, including Ruby calls and IV generation. It excludes extra cipher construction for setup and IV length. The rest includes native work too, such as JSON and Base64. Controls overlap; they do not sum to the pair. All individual windows include loop overhead; paired differences cancel it. `NA` rejects non-flat JIT windows: both YJIT empty controls, 4.0.10 YJIT PATCH, master YJIT no-fallback read and both ZJIT signed reads.

The wrapper estimate subtracts a direct successful reader from the same call via Rails Rotator. The empty-list difference prices keyword extraction, forwarding and dispatch together (1,620 Ir on 4.0.10 YJIT); adding a fallback costs another 2,852 for the catch path. Removing the wrapper would lose callback handling and fallback semantics. [dispatch.rb](dispatch.rb) keeps both catches but omits error handling, once yielding through a helper and once inlining them. These synthetic readers use a keyword-rest sink like the encryptor. They price possibilities, not exact changes or strict bounds. The helper control costs **611 and 1,148 extra Ir** on the two YJIT builds. Inlining would duplicate the error path or move it into the public method. Its optimistic saving exceeds GET A/A on 4.0.10 YJIT and master interpreter, and barely clears master YJIT PATCH (404 vs 387 Ir). The tiny shares and broken fallback semantics rule it out even there.

December 19 open Rails issue and PR search (`ownership.tsv`, `paths.txt`): [59086](https://github.com/rails/rails/pull/59086) covers jar setup and caching, [59177](https://github.com/rails/rails/pull/59177) the legacy CBC upgrade, [59051](https://github.com/rails/rails/pull/59051) encoding, [60004](https://github.com/rails/rails/pull/60004) invalid input and [60433](https://github.com/rails/rails/pull/60433) pending writes. No competing rotator dispatch change found. Revisit if multiple rotations actually run on routine reads.

## Reproduction

Use the [raw archive](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/mec1/raw.tar.xz). Ruby release `a704b7cd95a42cc0cf5f307137bf3aac0285b915`, master `fa58f5ab5fbaed866952ed1d74bd6bd13c2df889`, GitHub source archives, `--enable-yjit --enable-zjit optflags=-O3`. Building from archives inside Lowrail stamped the build date on the release and the enclosing Lowrail revision `6b22f38402` on master. `verify.txt` records the full source pins and archive SHA256s: every regular file in each archive matched its build tree byte for byte. No comparisons across pins.

Build `script/cpu-census build --prefix "$PWD/.amp/in/orb-backup/vgc"`. Use `script/census setup --rails /absolute/path/to/rails@HEAD --ruby /prefix/bin/ruby --corpus censusmec40 --apps blog` and the seven other census apps on their `script/corpus` pins. For CodeTriage remove the obsolete `ActiveSupport.to_time_preserves_timezone = true` initializer line to boot. For Redprints move the primary CFP deadline in `config/data/cfps.yml` from December 14 to January 14, 2027 to keep the edit request open (otherwise 302; `closed-cfp.jsonl` holds the partial run). For master use `censusmecm`, `--ruby-overlays fixtures/corpus/frontier-master`, blog only.

Run `bash bench/upstream/mec1/run.sh /prefix 40 count default APP` for non-blog apps. For each blog pin (`40` or `m`), run `bash bench/upstream/mec1/run.sh /prefix PIN count CONFIG` for `default none codetriage header` then `bash bench/upstream/mec1/run.sh /prefix PIN MODE ARM` in order for `interpreter yjit zjit`, arms `a b` per mode. Run `ruby bench/upstream/mec1/report.rb raw` on the extracted data. [price.rb](price.rb) uses the census sampler with census 14 heap sizes, 200 warmups plus JIT conditioning, 10 whole requests or 100 controls per window. A/A is the absolute difference of independent processes, never a confidence interval. No wall timing.

Build a separate `script/bench-valgrind` prefix for the helper controls. For each pin, set `MEC_RAILS` to the absolute Rails checkout and export it. Both arms load the same Rails source; the subdirectory selects the synthetic controls.

```sh
script/upstream-bench --base "$MEC_RAILS" --candidate "$MEC_RAILS/activesupport" --gems '' --ruby "$ruby" --valgrind "$vg" --out "raw/dispatch$pin" --modes interp,yjit,zjit --names Main,Control -n 500 --warmup 500 bench/upstream/mec1/dispatch.rb
```
