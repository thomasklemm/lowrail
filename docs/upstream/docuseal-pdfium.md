# Docuseal with its own pdfium

**Docuseal now runs complete on the orb.** `script/install-pdfium` installs the libpdfium.so that Docuseal's
Dockerfile pins, adapted to glibc. With it, Docuseal passes bundle, boot, eager load and `rails runner` on Rails
8.1.4.1 and on main. Its whole suite, 247 examples with the browser system specs, passes on both Rails versions with
no per-test difference. On Ruby 4.1.0 it passes all 247 in the interpreter, YJIT and ZJIT, once one gem is bumped to a release that builds on 4.1. Nothing here is a Rails or Ruby regression, so there is no queue item.

Until now the boot check stopped Docuseal at eager load ("Could not load libpdfium library"), and the Ruby
differential ran only 107 of its examples. This record covers the library choice, the boot and suite results on both
Rails versions and on Ruby 4.1.0, and where each difference comes from.

## Docuseal's own build, repointed to glibc

Docuseal's Dockerfile (copy `6c416dd`) downloads `pdfium-musl-x86_64.zip` from docusealco/pdfium-binaries release
`20260920` and checks SHA-256 `bbca8a64…2ae0`. That release has musl, macOS and wasm builds only. Its
`MANIFEST.txt` names PDFium commit `34cb5701b`, which is upstream `chromium/8009` (`acf52a0b0`) plus two commits
(Rust JPEG decoding, off by default).

* **No public glibc build is equivalent.** Docuseal calls nine functions that upstream PDFium and bblanchon's
  builds don't export: `FPDF_ImportAcroForm`, `FPDF_HasOnlyDSSChanges`, `FPDF_RemoveOrphanObjects`,
  `FPDFPage_FixFormFields`, `FPDFPage_GetRotationRaw`, `FPDFPage_GetAnnotCountRaw`,
  `FPDFAnnot_GetFormFieldValueRaw`, `FPDFAnnot_GetFormFieldExportValueRaw` and `FPDFAnnot_IsCheckedRaw`. None of
  the fork's public patches adds them, so a rebuild from source can't reproduce the library. The earlier census used
  bblanchon `chromium/8125` with no-op stubs for the nine, which was never kept in setup.
* **The musl build runs on glibc after one edit.** It links libstdc++ statically and needs only `libc.so`. The
  script repoints that to `libc.so.6` with patchelf and adds a one-line shim for `atexit`, which glibc keeps in
  `libc_nonshared.a`. This follows the trueforge-org/containerforge Docuseal image. All 174 imports resolve
  (`LD_BIND_NOW=1`). They are standard C and pthread calls whose x86-64 layouts match between musl and glibc.
* **Checked against a native glibc build.** On 18 PDFs (17 from PDFium's `testing/resources` at `acf52a0b0`, plus
  Docuseal's `sample-document.pdf`), the patched library and bblanchon's glibc `chromium/8009` build report the same
  page sizes, rotations, annotation counts, rendered RGBA hashes and extracted text
  ([pdfium-diff.txt](../../bench/upstream/docuseal-pdfium/pdfium-diff.txt), probe
  [pdfium_diff.py](../../bench/upstream/docuseal-pdfium/pdfium_diff.py)).

`script/install-pdfium` is idempotent and pinned by the zip's SHA-256. It installs into `/usr/local/lib` with the
licenses. Apps declare it as `native:` in `Census::APPS`. `script/census setup`, every `script/rails-main-boot` run
and `script/ruby-differential run` call it for Docuseal, so a fresh orb needs no manual step. `.agents/setup` stays
unchanged, because only Docuseal needs it. Docuseal's census copy and its differential copy both load pdfium:
production eager load requires `lib/pdfium.rb`, and 175 of the 247 examples call into it (below).

## Boot on Rails 8.1.4.1 and main

`script/rails-main-boot --apps docuseal`, Ruby 4.0.10, v8.1.4.1 (`3f290b759c`) against main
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

No test changes outcome. Main prints two deprecations that 8.1.4.1 doesn't. Both are intended 8.2 deprecations,
and Docuseal has to change its code before Rails 8.3:

* `Arel::Table.new` with a positional table name, 104 times from `lib/webhook_urls.rb:31`
  (rails/rails#59574, ours, merged 2026-11-25; CHANGELOG entry).
* Skipping `verify_authenticity_token`, twice during requests (rails/rails#56369, merged 2025-12-15 and not
  backported to 8.1). Docuseal skips it in `sessions_controller.rb` and `send_submission_email_controller.rb`; the
  warning's location prints as a middleware in `config/environments/test.rb`.

Two edits made the comparison fair. Both apply to both trees and to the test copy only:

* **Docuseal's own `lib/webhook_urls.rb`.** The census overlay `pg-census/docuseal.patch` switches it to
  `Arel::Table.new(name: …)`, which only main accepts. With the overlay, 14 request specs fail on 8.1.4.1 with
  `ArgumentError`. The overlay also pins Docuseal's `rails` to main `5810776eec`; upstream Docuseal uses the
  rubygems release.
* **bullet 8.1.0 → 8.3.1.** On main the test environment doesn't load: bullet 8.1.x raises "Bullet does not support
  active_record 8.2.0.alpha yet". bullet 8.2.0 and later support 8.2. This is the same gap the ZJIT app differential
  recorded.

The first 8.1.4.1 run had one system-spec failure, `Ferrum::PendingConnectionsError` on the first page load while
Chrome warmed up. It passed in the rerun and in every later run.

## The 107 examples were the non-browser specs

The 2026-11-27 differential ran 107 examples because `script/ruby-differential` excludes `spec/system/**`. Those
are the 140 browser examples, which need Chrome. The 107 are the job, lib and request specs, and all passed then
with the stubbed library. libpdfium wasn't the reason. All 107 call into libpdfium, because the template factory opens and renders Docuseal's sample PDF. A counting probe over the whole suite saw 175 examples call 24 pdfium functions, mostly loading, rendering and the form environment ([pdfium-calls.json](../../bench/upstream/docuseal-pdfium/pdfium-calls.json)). The census build served those calls from bblanchon's library. Of the nine Docuseal-only functions it stubbed, the suite calls one, `FPDFPage_GetAnnotCountRaw`, once (`templates_upload_spec`). With Chrome, the whole suite runs 247.

## Ruby 4.1.0

Rails 8.1.4.1, the same Docuseal code. Docuseal's lockfile doesn't install on 4.1.0: numo-narray-alt 0.10.3 calls
`rb_alloc_tmp_buffer` with two arguments, and 4.1 adds a third. This is the known gem gap in
[gems-on-master.md](gems-on-master.md), fixed in 0.10.7. With the existing one-gem bump
(`frontier-master/docuseal.patch`), both Rubies resolve the same gem versions, and every run below uses that lock.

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
* aarch64: the script pins the aarch64 zip's checksum, but only x86-64 ran here.
* Eight of the nine Docuseal-only functions. They have no native build to compare with, and the suite calls only
  `FPDFPage_GetAnnotCountRaw`, once. Form import, signature (DSS) checks and form-field fixing stay untested.

## Raw runs

The harness is in [`bench/upstream/docuseal-pdfium/`](../../bench/upstream/docuseal-pdfium/): `suite.sh` runs one
tree, `outcomes_diff.rb` compares two runs and their deprecations, and `outcomes_tsv.rb` writes
[outcomes.tsv](../../bench/upstream/docuseal-pdfium/outcomes.tsv) (every test in all nine runs). Outcomes, logs, the
lockfiles and the full libpdfium call counts are in lowrail-data at
[`bench/upstream/docuseal-pdfium/runs-2026-12-29.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/f054b66294855c9cb6874a067777783170df8072/bench/upstream/docuseal-pdfium/runs-2026-12-29.tar.xz)
(manifest row in `data.tsv`).
