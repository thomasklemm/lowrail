# Docuseal with its own pdfium

**Docuseal now runs complete on the orb (x86-64).** `script/install-pdfium` installs the libpdfium.so that
Docuseal's Dockerfile pins, adapted to glibc. With it, Docuseal's census copy (with its `pg-census` overlay) passes
bundle, boot, eager load and `rails runner` on Rails 8.1.4.1 and on main. Its whole suite, 247 examples with the browser system specs, passes on both Rails versions with
no per-test difference. On Ruby 4.1.0 it passes all 247 in the interpreter, YJIT and ZJIT, with the existing frontier overlay (numo-narray-alt bumped to a release that builds on 4.1, five gems built from
source). No regression showed up in these configurations, so there is no queue item.

Until now the boot check stopped Docuseal at eager load ("Could not load libpdfium library"), and the Ruby
differential ran only 107 of its examples. This record covers the library choice, the boot and suite results on both
Rails versions and on Ruby 4.1.0, and where each difference comes from.

## Docuseal's own build, repointed to glibc

Docuseal's Dockerfile (copy `6c416dd`) downloads `pdfium-musl-x86_64.zip` from docusealco/pdfium-binaries release
`20260920` and checks SHA-256 `bbca8a64…2ae0`. That release has musl, macOS and wasm builds only. Its
`MANIFEST.txt` names PDFium commit `34cb5701b`, which is upstream `chromium/8009` (`acf52a0b0`) plus two commits
(Rust JPEG decoding, off by default).

* **The pinned release has no glibc asset, and bblanchon's glibc `chromium/8009` build lacks nine functions
  Docuseal binds: `FPDF_ImportAcroForm`, `FPDF_HasOnlyDSSChanges`, `FPDF_RemoveOrphanObjects`,
  `FPDFPage_FixFormFields`, `FPDFPage_GetRotationRaw`, `FPDFPage_GetAnnotCountRaw`,
  `FPDFAnnot_GetFormFieldValueRaw`, `FPDFAnnot_GetFormFieldExportValueRaw` and `FPDFAnnot_IsCheckedRaw`. None of
  the fork's public patches adds them, so I found no way to rebuild the library from public sources. The earlier census used
  bblanchon `chromium/8125` with no-op stubs for the nine, which was never kept in setup.
* **The x86-64 musl build runs on glibc after one edit.** It links libstdc++ statically and needs only `libc.so`
  (musl's libc includes libm). The script repoints that to `libc.so.6`, adds `libm.so.6` and a one-line shim for
  `atexit`, which glibc keeps in `libc_nonshared.a`, following the trueforge-org/containerforge Docuseal image.
  `ldd -r` then reports no undefined symbol among its 163 strong imports (11 more are weak), and it survives 20
  init, destroy and `dlclose` cycles (Astra's review). The types these imports share (stat, dirent, jmp_buf,
  pthread mutex and cond, mbstate) have the same x86-64 sizes in musl and glibc. That is not a general ABI proof,
  and the shim owns `atexit` registrations, so both libraries stay loaded for the process lifetime.
* **Not on aarch64.** There the musl build hands `pthread_mutex_init` a 40-byte mutex and glibc writes 48, so the
  script refuses to install.
* **Checked against a native glibc build.** On 18 PDFs (17 from PDFium's `testing/resources` at `acf52a0b0`, plus
  Docuseal's `sample-document.pdf`), the patched library and bblanchon's glibc `chromium/8009` build report the same
  page sizes, rotations, annotation counts, rendered RGBA hashes and extracted text on the 17 that load (18 pages);
  `bug_1124998.pdf` fails to load with error 4 on both
  ([pdfium-diff.txt](../../bench/upstream/docuseal-pdfium/pdfium-diff.txt), probe
  [pdfium_diff.py](../../bench/upstream/docuseal-pdfium/pdfium_diff.py)).

`script/install-pdfium` is idempotent and pinned by the zip's SHA-256. It installs both libraries into
`/usr/local/lib` with the licenses and a versioned marker that hashes both. Apps declare it as `native:` in
`Census::APPS`, and `Census.env_for` installs it once per process. So every census tool that runs Docuseal gets it
(setup, run, watch, `cpu-census`, `framework-probe`, `rails-main-boot`, where a failure stays with Docuseal), and
`script/ruby-differential` does the same in its own `env`. A fresh orb needs no manual step. `.agents/setup` stays
unchanged, because only Docuseal needs it. Docuseal's census copy and its differential copy both load pdfium:
production eager load requires `lib/pdfium.rb`, and 175 of the 247 examples call into it (below).

## Boot on Rails 8.1.4.1 and main

`script/rails-main-boot --apps docuseal`, Ruby 4.0.10, the census copy with `pg-census/docuseal.patch` (which pins
`rails` and guards a production-only `ActiveStorage::LogSubscriber.detach_from` call), v8.1.4.1 (`3f290b759c`) against main
[`e74ea732ce`](https://github.com/rails/rails/commit/e74ea732ce703f13c54667a8408c4674448e9d12): bundle, boot,
eager load and runner pass on both trees
([results.json](../../bench/upstream/docuseal-pdfium/boot/results.json)). The weekly check reports Docuseal in
full from its next run.

## Whole suite, Rails 8.1.4.1 against main

Ruby 4.0.10, interpreter, `rspec --order defined`, system specs in headless Chrome 158 through Cuprite, a separate
test database per tree.

| Tree | Examples | Pass | Fail | Time |
| --- | ---: | ---: | ---: | ---: |
| v8.1.4.1 | 247 | 247 | 0 | 196 s |
| main `e74ea732ce` | 247 | 247 | 0 | 179 s |

No test changes outcome. Main prints two deprecations that 8.1.4.1 doesn't. Both are intentional deprecations on
main, and Docuseal has to change its code for them:

* `Arel::Table.new` with a positional table name, 104 times from `lib/webhook_urls.rb:31`, removed in Rails 8.3
  (rails/rails#59574, ours, merged 2026-11-25; CHANGELOG entry).
* Skipping `verify_authenticity_token`, twice during requests (rails/rails#56369, merged 2025-12-15 and not
  backported to 8.1), removed "in a future Rails version". Docuseal skips it in `sessions_controller.rb` and `send_submission_email_controller.rb`; the
  warning's location prints as a middleware in `config/environments/test.rb`.

Two edits made the comparison fair. Both apply to both trees and to the test copy only. Beyond Rails itself, main's
lock also moves marcel 1.2.1 to 2.1.0 and adds herb, psych, ractor-dispatch and stringio, which Rails main requires.

* **Docuseal's own `lib/webhook_urls.rb`.** The census overlay `pg-census/docuseal.patch` switches it to
  `Arel::Table.new(name: …)`, which only main accepts. With the overlay, 14 request specs fail on 8.1.4.1 with
  `ArgumentError`. The overlay also pins Docuseal's `rails` to main `5810776eec`; upstream Docuseal uses the
  rubygems release.
* **bullet 8.1.0 → 8.3.1.** On main the test environment doesn't load: bullet 8.1.x raises "Bullet does not support
  active_record 8.2.0.alpha yet". bullet 8.2.0 and later support 8.2. This is the same gap the ZJIT app differential
  recorded.

The first 8.1.4.1 run (before the bullet bump, its log overwritten and not archived) had one system-spec failure,
`Ferrum::PendingConnectionsError` on the first page load while Chrome warmed up. It passed in every later run.

The suites ran on the first version of the adaptation, which lacked the `libm.so.6` entry; Ruby links libm, so the
symbols resolved the same way. The current version renders the 18 PDFs identically to the native build too.

## The 107 examples were the non-browser specs

The 2026-11-27 differential ran 107 examples because `script/ruby-differential` excludes `spec/system/**`. Those
are the 140 browser examples, which need Chrome. The 107 are the job, lib and request specs, and all passed then
with the stubbed library (all seven November files list exactly these 107). libpdfium wasn't the reason. 102 of the 107 call into libpdfium (every job and request spec; the five lib specs don't), because the template factory opens and renders Docuseal's sample PDF. A counting probe over the whole suite saw 175 examples call 23 pdfium functions, mostly loading, rendering and the form environment, plus `FPDF_DestroyLibrary` at exit ([pdfium-calls.json](../../bench/upstream/docuseal-pdfium/pdfium-calls.json)). The census build served those calls from bblanchon's library. Of the nine Docuseal-only functions it stubbed, the suite calls one, `FPDFPage_GetAnnotCountRaw`, once (`templates_upload_spec`). With Chrome, the whole suite runs 247.

## Ruby 4.1.0

Rails 8.1.4.1, the same Docuseal code with its locked bullet 8.1.0. Docuseal's lockfile doesn't install on 4.1.0:
numo-narray-alt 0.10.3 calls `rb_alloc_tmp_buffer` with two arguments, and 4.1 adds a third. This is the known gem
gap in [gems-on-master.md](gems-on-master.md), fixed in 0.10.7. The existing `frontier-master/docuseal.patch` bumps
it and builds pg, sqlite3, ffi, herb and nokogiri from source (no 4.1 binaries). With it both Rubies resolve the same
gem versions, and every run below uses that lock.

| Ruby | Mode | Examples | Pass | Time | Per-test difference against 4.0.10 interpreter |
| --- | --- | ---: | ---: | ---: | --- |
| 4.0.10 | interpreter | 247 | 247 | 195 s | (base) |
| 4.0.10 | YJIT | 247 | 247 | 186 s | none |
| 4.1.0 | interpreter | 247 | 247 | 184 s | none |
| 4.1.0 | YJIT | 247 | 247 | 182 s | none (none against 4.0.10 YJIT either) |
| 4.1.0 | ZJIT | 247 | 247 | 174 s | none |

4.1.0 is `149c31e378`, built from source with YJIT and ZJIT (`script/install-ruby`); 4.0.10 is mise's precompiled
build, which has YJIT but no ZJIT. Each run checked that its JIT was on. Neither Ruby prints a warning, Rails
deprecations included, and with `-W:deprecated` both still pass 247 with no warning. Times come from single runs on
a shared 2 vCPU orb and are not a benchmark.

## Not verified

* Docuseal's `HEADLESS` and multitenant paths, and anything only its production deployment runs.
* aarch64: unsupported (above).
* That the patched library is safe for every TLS and unload pattern; only the checks above ran.
* Eight of the nine Docuseal-only functions. They have no native build to compare with, and the suite calls only
  `FPDFPage_GetAnnotCountRaw`, once. Form import, signature (DSS) checks and form-field fixing stay untested.

## Raw runs

The harness is in [`bench/upstream/docuseal-pdfium/`](../../bench/upstream/docuseal-pdfium/): `suite.sh` runs one
tree, `outcomes_diff.rb` compares two runs and their deprecations, and `outcomes_tsv.rb` writes
[outcomes.tsv](../../bench/upstream/docuseal-pdfium/outcomes.tsv) (every test in all nine runs). Outcomes, logs, the
lockfiles and the full libpdfium call counts are in lowrail-data at
[`bench/upstream/docuseal-pdfium/runs-2026-12-29.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/f054b66294855c9cb6874a067777783170df8072/bench/upstream/docuseal-pdfium/runs-2026-12-29.tar.xz)
(manifest row in `data.tsv`).
