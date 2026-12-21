# Full test gates and prerequisite coverage

Run full gem gates with **`LOWRAIL_STRICT_GATES=1`**. Missing local tooling or
development gems then fail the affected test instead of silently skipping it.
Without strict mode, partial developer runs may skip those prerequisites.
Every run prints a **Lowrail gate summary** listing each skipped test's full
class/method name and reason, even without `--verbose`, on Minitest 5 and 6.
An optional skip is not coverage of that integration.

## One-command primary gate

```sh
mise exec ruby@4.0.7 -- script/gate
# Only populate reusable prerequisites (also called by .agents/setup):
mise exec ruby@4.0.7 -- script/gate --prepare
```

The helper keeps a physical per-Ruby Rack-3-only home in `.lowrail/gate-gems`,
installs the dependencies listed below, prepares both exact blog specimens
with `script/corpus`, and runs `script/rails-suite --prepare`. Existing stale
specimens are refused, never replaced. It then builds the debug CLI, runs the
unfiltered strict gem suite and all six original bench suites plus screen
(seed 1729), and runs `cargo test --locked`. It continues after failures so
the receipt cannot silently omit later gates. Service-backed corpus apps and
the Ruby 4.1 matrix remain separate; this is the primary Ruby 4.0.7 gate.

Logs and a JSON receipt go to a new `.lowrail/gate/<SHA>-<run>/` directory;
`--output NEW_DIR` overrides it. Receipts retain the exact SHA, dirty-tree
flag, commands/exits, MT_CPU (default 8), maximum OS-thread census observed
at test boundaries, and per-suite totals plus every named skip. Missing
executables are named skipped steps and make the overall gate fail; strict
test prerequisite failures remain failures. Optional named skips are still
printed, not represented as exercised coverage. No app production database
or other workload's gem home is modified. Setup caches these prerequisites
in future orb snapshots once its changes reach the default branch.

From the repository root, build the current CLI and run Rust tests first:

```sh
mise exec -- cargo build --locked
mise exec -- cargo test --locked
```

Rust's types integration gate also needs Python 3.9+ to exercise the public
argument-observation reducer, including refusal before any in-app output and
external aliases with relative format-2 facts. It does not boot an app.

The gem Rake task excludes `bench/`. Its benchmark-harness tests are a
**separate required gate**, not optional coverage. From the repository root,
run every top-level suite in its own process:

```sh
(
  command -v valgrind >/dev/null || exit 1
  for test in bench/*_test.rb; do
    LOWRAIL_STRICT_GATES=1 mise exec ruby@4.0.7 -- ruby "$test" --verbose --seed=1729 || exit "$?"
  done
)
```

Valgrind and its headers are required for the counter-boundary tests;
`.agents/setup` installs them. Without it, those bench tests currently skip
even with `LOWRAIL_STRICT_GATES=1`, so a skipped run is not the full gate.
`PassBenchTest` must preserve visible rejection of stale or refused artifacts
before probing or measuring; a different first refusal reason is not a
successful measurement or a reason to bypass preflight.

Assertion totals can depend on the live OS-thread census. With Ruby 4.0.7,
Minitest 6.0.6 and the same Valgrind, the six original suites produce:

| Suite | Runs | Assertions |
|---|---:|---:|
| `ar_diagnostics_test.rb` | 2 | 16 |
| `callback_survey_test.rb` | 1 | 10 |
| `pass_test.rb` | 17 | 243 |
| `profile_summary_test.rb` | 1 | 9 |
| `rails_drift_test.rb` (removed 2026-12-21) | 1 | 11 |
| `request_pairs_test.rb` | 17 | 312 or 352 |

The last suite's
`test_worker_overlap_distinguishes_window_work_from_boot_and_unknown_migrations`
checks every available OS thread: eight fixed assertions plus five per thread
(Minitest 6 counts `assert_operator` and `assert_match` as two each).
A controlled run with `MT_CPU=8` observes 10 threads and makes 58 assertions
in that test; `MT_CPU=16` observes 18 and makes 98. This reproduces the full
**39/601 versus 39/641** difference with no skips or different counter path.
Record the environment and named outcomes, not just an assertion total.
The new `screen_test.rb` is an additional suite, not part of those six.

From `gem/`, run both complete suites, without test filters:

```sh
LOWRAIL_STRICT_GATES=1 mise exec -- rake test TESTOPTS='--verbose --seed=1729'
LOWRAIL_STRICT_GATES=1 mise exec ruby@4.1.0-preview1 -- rake test TESTOPTS='--verbose --seed=1729'
```

Use `--seed=1729`, not a separate seed argument, with Rake's test loader.
Keep the command, Ruby version, exact commit, counts, **named skips**, and
failures with gate evidence. Rebase before publication and rerun affected
gates on the rebased head; an older green summary is not current coverage.

## Preparing prerequisites

### Isolate the unbundled Rails test gem home

The strict gate needs a **Rack-3-only gem home for each Ruby**. A shared home
containing Rack 2 / rack-session 1 for older corpus workloads can make
unbundled fixture subprocesses activate those gems before Rails 8 requires
Rack 3. This produces activation failures, not runtime regressions. Do not
uninstall another workload's gems or weaken the fixtures to hide the conflict.
Use a fresh per-Ruby home and install the prerequisites below into it, or
make a disposable **physical copy** of an already prepared home:

```sh
# Run before exporting a custom GEM_HOME; source_gems must be this Ruby's home.
source_gems=$(mise exec ruby@4.0.7 -- ruby -e 'print Gem.dir')
gate_gems=$(mktemp -d "${TMPDIR:-/tmp}/lowrail-test-gems-4.0.7.XXXXXX")
for component in gems specifications extensions; do
  if test -d "$source_gems/$component"; then
    cp -a --reflink=auto "$source_gems/$component" "$gate_gems/"
  fi
done
# Remove legacy Rack candidates ONLY from this newly created disposable copy.
rm -rf "$gate_gems"/gems/rack-2.* "$gate_gems"/gems/rack-session-1.*
rm -f "$gate_gems"/specifications/rack-2.*.gemspec \
  "$gate_gems"/specifications/rack-session-1.*.gemspec
export GEM_HOME="$gate_gems" GEM_PATH="$gate_gems"
mise exec ruby@4.0.7 -- ruby -e 'puts RUBY_DESCRIPTION; puts Gem.path; %w[rack rack-session].each { |n| puts Gem::Specification.find_all_by_name(n).map(&:full_name) }'
```

The copy command above uses GNU `cp` (Linux); on systems without reflinks,
use a physical recursive copy. Do **not** symlink the gem directories:
source-path certificates intentionally compare the actual installed source
paths, and a symlinked home can correctly refuse an otherwise positive
fixture. Native extensions and gem homes must not be reused across Ruby
versions. For the Ruby 4.1 gate, prepare its own home from that Ruby's gems;
do not leave the Ruby 4.0.7 exports active. Set **both** `GEM_HOME` and
`GEM_PATH` for dependency installation, corpus preparation and the strict
command, including its child processes. Keep the original home unchanged.

### Install dependencies and prepare retained fixtures

Install dependencies for **each** Ruby, not just the primary installation.
The local integration tests require Rails/Active Record 8.1.4, sqlite3, bcrypt,
prism, bootsnap, require-hooks, freezolite, Rack, RSpec and minitest-mock.
The Inertia matrix requires inertia_rails **3.21.2, 3.22.0 and 3.23.0**;
the public analogues also need vite_ruby **3.11.1** and rails_vite **0.3.0**.
The digest fixture pins **digest 3.2.1** for positive coverage: a newer,
uncertified Digest implementation must still refuse, not lose its guard.
Install **Prism 2.0.0** and **sorbet-runtime 0.5.12435** from the gemspec's
development dependencies, plus **Prism 1.4.0** and **minitest 5.27.0** for
the deliberately older locked-parser regression. `minitest-mock 5.27.0`
is a different gem; it does not install Minitest 5. The main runner can use
Minitest 6 (which resolves Prism 1.x); do not force Prism 2 into that runner.
Unbundled test fixtures load their runner first so Rails cannot select an
incompatible Prism independently of Minitest.

The verification-test certificate's positive fixture requires **Bootsnap
1.26.0**. Its compiler-policy certificate intentionally refuses the older
1.18.6 API (`verification_bootsnap_compiler_unknown`); the ordinary loader
matrix still exercises 1.18.6 when installed. Do not relax that certificate.
The fixture Gemfile and individual scenarios are the version constraints.
Tests never install gems or fetch apps automatically.

For the primary Ruby, install the local prerequisites explicitly:

```sh
mise exec ruby@4.0.7 -- gem install rails -v 8.1.4 --no-document
mise exec ruby@4.0.7 -- gem install sqlite3 bcrypt require-hooks freezolite rspec --no-document
mise exec ruby@4.0.7 -- gem install bootsnap -v 1.26.0 --no-document
mise exec ruby@4.0.7 -- gem install prism -v 2.0.0 --no-document
mise exec ruby@4.0.7 -- gem install prism -v 1.4.0 --no-document
mise exec ruby@4.0.7 -- gem install sorbet-runtime -v 0.5.12435 --no-document
mise exec ruby@4.0.7 -- gem install minitest -v 5.27.0 --no-document
mise exec ruby@4.0.7 -- gem install minitest-mock -v 5.27.0 --no-document
for version in 3.21.2 3.22.0 3.23.0; do
  mise exec ruby@4.0.7 -- gem install inertia_rails -v "$version" --no-document
done
mise exec ruby@4.0.7 -- gem install vite_ruby -v 3.11.1 --no-document
mise exec ruby@4.0.7 -- gem install rails_vite -v 0.3.0 --no-document
```

Public build tests use `target/debug/lowrail`, not a separately built release
binary. If it is absent, they run `cargo build --locked`; a failed build is
a failure in either mode, while absent Cargo follows strict prerequisite
handling. Build explicitly before full gates to avoid using a stale binary.
Repository fixtures are copied into disposable directories. The sealed form
test creates its own production schema and rows there, without depending on
or modifying a developer's corpus production database.

**The four `real-blog` gates are required in strict mode.** Prepare them from
the repository root with:

```sh
bash script/corpus real-blog
```

This fetches the pinned Roundhouse generator, generates a Rails 8.1.4 blog,
installs its bundle and prepares its database. In the prepared orb it took
about **28 seconds**, so its absence is not an expensive-setup exemption.
The generated Gemfile pins
`gem "rails"` to one exact audited release (`LOWRAIL_RAILS`, default 8.1.4), because the passes are certified per
release ([rails-pins.md](../rails-pins.md)). `script/gate` prepares one gem home and one corpus per release in
`Lowrail::RailsPins` (8.1.4.1 under `.lowrail/gate-gems/…-rails-8.1.4.1` and `.corpus/rails-8.1.4.1/`) and runs
the gem suite in each.

Blogs generated before that pin say `"~> 8.1.4"`, so their bundles installed
Rails 8.1.4.1 into the gate's gem home. `script/corpus` (and with it
`script/gate --prepare`) refuses a `real-blog` whose Gemfile and lock do not
both name the release, and `script/gate-gems` a home holding another Rails.
Orb setup recovers on its own: `script/gate --prepare --recover` deletes a
release's generated `real-blog` and gem home together when either is stale,
then rebuilds both; plain `script/gate` keeps refusing. To clean by hand, delete
`.corpus/real-blog` (it is generated, not retained), then either start a fresh
gate home with `rm -rf .lowrail/gate-gems` or remove the newer Rails from the
existing one:

```sh
home=$(ls -d .lowrail/gate-gems/4.0.7-*)
GEM_HOME=$home GEM_PATH=$home mise exec ruby@4.0.7 -- gem uninstall -x -I $(printf '%s:8.1.4.1 ' \
  rails railties actionpack actionview activerecord activemodel activesupport activejob \
  actionmailer actionmailbox actioncable activestorage actiontext)
mise exec ruby@4.0.7 -- script/gate --prepare
```

The separate `real-blog-r4` used by sealed experiments does not satisfy the
`real-blog` test path. Missing source/lock/bundle and `LOWRAIL_REAL_BLOG=0`
fail these strict gates; ordinary partial runs can still skip them by name.
Install the generated bundle for each Ruby being tested, in a disposable
copy if its platform lock needs adjustment.

**Ruby 4.0.7 sealed/render-certificate gates also require the retained
`real-blog-r4` specimen**, not a fresh generation under that dirname:

```sh
bash script/corpus real-blog-r4
```

This extracts `fixtures/corpus/real-blog-r4-retained.tgz`, installs the
frozen bundle and prepares a disposable test database. Keep production
screen copies separate: `storage_seed` replaces the entire disposable
storage tree, including test databases. If that copy was used for a screen,
rerun this preparation before Rust's generated-attribute facts gate; an
empty test schema cannot materialize `Article#title`.

The 50,425-byte
archive is a source-only repack of the previously certified specimen, not
byte-identical to the original archive or a newly approved baseline. Its
SHA256 is `b1dd980b6689bf2b3912691e527d74e0b7699fb32cb53169791c24879f0c0a99`;
the [published original archive](../prism-2.md) has SHA256
`56d74970a6531ff667e62a8a32c396c8cddb6e78991f5b2a7825c1dfcd7a180c`.
The repack contains app/support source, the original lock and archive-level
`runtime-pins.json` provenance metadata; no credentials, keys, `.kamal`,
storage, databases, logs or caches. The helper extracts only the app,
including its `.lowrail-corpus-source` marker; `runtime-pins.json` remains
in the tracked archive, not in the app. The executable certificate remains
`fixtures/corpus/blog-entropy-controls.json`. Production gates create their
own schema/rows/seed.

Source SHA256 remains
`86ebd4a8c0b4acd8ecb302f81ee61e593bc2288ea8a44cb532c00c43a2c5f1cf`,
and lock SHA256 remains
`570c9c31129469dc2679780a9f7f7d26aca93e57e4e119250735322741ac8596`.
The existing entropy validator checks these and every runtime/site pin
unchanged. Fresh generation changes migration filenames/schema timestamps
and app-name-bearing source; updating those pins would certify a different
specimen. An existing mismatched directory is refused, never overwritten:
preserve it and prepare a new DIRNAME, then use `LOWRAIL_TEST_CORPUS_ROOT`
to select a corpus tree containing both required blogs (for example,
DIRNAMEs `health-corpus/real-blog` and `health-corpus/real-blog-r4`, with
`LOWRAIL_TEST_CORPUS_ROOT=/absolute/path/to/.corpus/health-corpus`). `--source-only`
extracts/checks retained source and lock without installing the bundle.

Other external apps/checkouts remain optional. Prepare them with
`script/corpus` and `script/rails-suite` when their coverage is required. Use
`LOWRAIL_TEST_CORPUS_ROOT` and `LOWRAIL_RAILS_CHECKOUT` for prepared copies.
An app that is present but fails boot/tests is **not** converted into a skip
(an unavailable real-blog bundle is a missing required prerequisite).
For a preview Ruby whose native gems are unavailable as binary packages,
prepare a disposable corpus copy and build its native gems from source;
do not rewrite the primary corpus locks. Prefer per-gem
`force_ruby_platform: true` for sqlite3/nokogiri/ffi over global
`BUNDLE_FORCE_RUBY_PLATFORM`, which also selects a Tailwind gem without its
platform executable.

## Inventory: required local prerequisite gates

All names below are in `gem/test/`. Missing prerequisites use
`LowrailTest#missing_prerequisite`: a named skip normally, a failure in strict
mode. CLI prerequisites are built automatically as described above.

| Test(s) | Missing prerequisite / reason |
|---|---|
| `ARGuardTest#test_epochs` | Active Record 8.1.4 / sqlite3 |
| `ARInstantiateTest#test_real_loading_matches_rails_across_mutation_and_overrides`; `#test_early_setup_preserves_locale_and_lazy_model_loading` | Rails / sqlite3 / bcrypt |
| `ARPlansTest#test_scoped_reader_preserves_rows_events_and_runtime_changes` | Rails / sqlite3 / bcrypt |
| `CompilerTest#test_public_build_keeps_boot_output_out_of_oracle_protocol` | Debug CLI; Rails / sqlite3 / bcrypt |
| `CompilerTest#test_sealed_build_respects_the_app_locked_prism_grammar` | Debug CLI; Rails / sqlite3 / bcrypt; Prism 1.4.0 and minitest 5.27.0 |
| `DigestMemoTest#test_public_lazy_version_fixture_is_sealed_only_and_test_mode_stays_original` | Debug CLI; rails, rails_vite, inertia_rails or vite_ruby (names reported individually); other locked dependencies fail bundle preparation |
| `E2ETest#test_late_rails_yjit_enable_reports_drift_and_keeps_fact_checks` | railties |
| `E2ETest#test_fast_path_stub_and_restore` | minitest/mock (minitest-mock on Minitest 6) |
| `E2ETest#test_real_blog_outcomes_identical_with_hooks` | `real-blog` source/bundle for the running Ruby; also fails strict mode if disabled with `LOWRAIL_REAL_BLOG=0` |
| `FactsRealBlogTest#test_rails_sections`; `#test_templates`; `#test_app_methods` | `real-blog/Gemfile.lock` and working bundle (`bash script/corpus real-blog`) |
| `FactsTest#test_sorbet_registry_does_not_execute_pending_sigs_or_app_methods` | sorbet-runtime 0.5.12435 |
| `InertiaConfigTest#test_binding_contract_across_supported_gems` | inertia_rails 3.21.2 / 3.22.0 / 3.23.0; missing versions listed |
| `InertiaConfigTest#test_plain_and_stale_build_controls`; `#test_private_binding_and_overridden_schema_are_not_installed` | inertia_rails 3.23.0 |
| `InertiaPropsTest#test_public_contract_and_every_post_entry_dispatch_boundary`; `#test_each_mutation_private_visibility_and_stale_fallback`; `#test_nonmain_ractor_keeps_the_original_resolver` | inertia_rails 3.21.2 / 3.22.0 / 3.23.0; missing versions listed |
| `JitDiagnosticsTest#test_request_only_targeted_tracing_is_not_mislabeled_as_global` | Rack |
| `LoadHooksTest#test_bootstrap_and_targeted_completion_preserve_lazy_loading_and_jit_returns` | Rails / sqlite3 / bcrypt |
| `LoaderTest#test_composes_with_bootsnap_in_both_orders` | bootsnap |
| `LoaderTest#test_freezolite_and_bootsnap_in_every_order_with_cold_and_warm_caches`; `#test_source_transforms_are_not_bypassed` | freezolite / require-hooks |
| `LoaderTest#test_load_iseq_state_matches_off_during_build_and_cold_and_warm_delivery`; `#test_cached_hijacks_do_not_inherit_bootsnap_compiler_options` | require-hooks / bootsnap |
| `MaterializeTest#test_steps_run_in_order_with_deltas`; `#test_model_surface`; `#test_templates_are_compiled_and_linked_to_their_script`; `#test_generated_scripts_cover_attribute_methods` | Rails / sqlite3 / bcrypt (setup) |
| `MemoTest#test_passive_rspec_reporter_keeps_its_lifecycle_without_hiding_other_tracing` | rspec-core |
| `MemoTest#test_public_inertia_vite_version_keeps_its_own_file_and_time_semantics` | vite_ruby 3.11.1 / inertia_rails 3.23.0 |
| `MinitestPluginTest#test_opt_in_load_census_observes_but_never_forces_autoloads` | Rails / sqlite3 / bcrypt |
| `MinitestPluginTest#test_rails_parallel_workers` | Active Support parallelization |
| `ObserveTest#test_suite_passes_with_recorder`; `#test_definitions_after_boot`; `#test_type_samples_are_bounded`; `#test_lightweight_types_only_run_preserves_samples_and_outcomes` | Rails / sqlite3 / bcrypt (setup) |
| `PreloadPlansTest#test_plans_keep_rails_results_and_invalidate`; `#test_preexisting_preloader_wrappers_are_not_bypassed` | Active Record 8.1.4 / sqlite3 |
| `PreloadPlansTest#test_inherited_singleton_getter_fact_names_its_real_owner` | Rails / sqlite3 / bcrypt |
| `RSpecReporterTest#test_rubyopt_outcomes_with_and_without_lowering` | rspec-core |
| `SealedLinkTest#test_cold_opt_in_delivery_preserves_response_effects_and_refuses_foreign_receivers` | On Ruby 4.0.7: debug CLI; Rails / sqlite3 / bcrypt |
| `SqlTraceTest#test_trace_detects_changed_queries_not_bind_values`; `#test_full_trace_lines`; `#test_disabled` | Active Record 8.1.4 / sqlite3 |
| `SuppressedHooksTest#test_old_guarded_artifacts_follow_suppressed_mutations_and_production_sealed_units_hit` | Rails / sqlite3 / bcrypt / inertia_rails 3.23.0 |
| `TestCertificateTest#test_natural_generation_releases_pending_once_and_live_resets_do_not_retire`; `#test_real_config_builder_bootsnap_and_method_mutations_retire_stickily`; `#test_active_parent_forks_original_child_with_no_inherited_authority_or_counters`; `#test_actual_parallel_policy_mismatch_refuses_despite_workers1` | Rails / sqlite3 / bcrypt; Bootsnap 1.26.0 compiler API |
| `TestCertificateTest#test_render_missing_or_mismatched_view_context_certificate_stays_original`; `#test_render_mutation_and_fork_authority_are_sticky_and_unit_local`; `#test_render_name_and_tag_dispatch_bypass_existing_view_reflection` | On Ruby 4.0.7: retained `real-blog-r4` source/bundle and debug CLI |
| `BlogProductionTest#test_cold_sealed_admission_does_not_prepare_the_app`; `#test_terminal_completion_distinguishes_pending_jobs_from_drained_cable` | Retained `real-blog-r4` source/bundle and debug CLI; entropy companions require its unchanged source/lock/runtime pins |
| `ViewTest#test_default_link_to_observes_a_suppressed_redefinition_after_warmup`; `#test_name_expression_can_change_the_actual_builder_before_link_to`; `#test_to_param_can_change_the_actual_route_formatter_without_replaying_conversion` | Debug CLI; Rails / sqlite3 / bcrypt |
| `FormScaffoldTest#test_public_sealed_build_preserves_forms_observers_and_refuses_custom_builder`; `#test_passive_production_token_and_collection_public_artifact` | On Ruby 4.0.7: retained `real-blog-r4` source/bundle and debug CLI; production schema/rows prepared in the test copy |

## Inventory: intentional optional skips (also named in strict mode)

| Test(s) | Reason |
|---|---|
| `MaterializeCorpusTest#test_real_blog`; `#test_campfire` | Corresponding `real-blog-r4` / `campfire` corpus lock absent |
| `ObserveCorpusTest#test_real_blog_suite` | `real-blog-r4/Gemfile.lock` absent |
| `RailsSuiteReportTest#test_separate_build_does_not_change_view_primary_key_results` | Rails checkout `RAILS_VERSION` absent (`script/rails-suite`) |
| `RailsSuiteReportTest#test_profiling_preserves_backtrace_cleaner_results` | Rails checkout or prepared `.lowrail/rails-suite/Gemfile` absent |
| `SealedLinkTest#test_cold_opt_in_delivery_preserves_response_effects_and_refuses_foreign_receivers` | Fixture is certified only on Ruby 4.0.7; other Ruby version printed |
| `FormScaffoldTest#test_public_sealed_build_preserves_forms_observers_and_refuses_custom_builder`; `#test_passive_production_token_and_collection_public_artifact`; `BlogProductionTest#test_cold_sealed_admission_does_not_prepare_the_app` | Same Ruby 4.0.7 boundary |

Although the two blog corpus observer tests can individually skip when
`real-blog-r4` is absent, that absence does not exempt the required sealed
gates above from strict-mode failure.

Skips/pending examples inside the Minitest and RSpec reporter **fixture
suites** intentionally test outcome reporting. They are not missing gem-test
prerequisites or exceptions to strict mode. `TestHelperTest` similarly proves
the normal/strict failure and optional-skip contracts in child suites.

## Main health check (2026-10-22)

This is the pre-runtime-fix snapshot. At this point **main was NOT green:
the full primary gem gate still had a real runtime defect**, not merely
missing prerequisites. The subsequent
[whole-artifact refusal](#sealed-ancestry-runtime-refusal-2026-10-22) retains
the failing witness and resolves it without claiming unsafe optimization.
With the retained fixture prepared, the all-sealed cold witness exposes
`Templates::CompiledSource` on `ActionView::Template` and
`PreloadPlans::Hook` on `ActiveRecord::Associations::Preloader` in the on arm
only. The off/on holder ancestry and loaded-holder census differ. These are
the [recorded open correctness failures](../decisions-prototype.md#full-ancestry-is-observable-2026-10-21),
not entropy noise or permission to filter ancestors. Runtime/performance
paths and the failing comparison are unchanged by this health-check work.

The initial fresh-main run on `a9a71db` used Ruby 4.0.7, Minitest 6.0.6,
Rails 8.1.4, both Bootsnap 1.18.6/1.26.0, the documented local gems, the
generated `real-blog` plus a newly generated `real-blog-r4`, and the prepared
Rails v8.1.4 component checkout/bundle. It produced **193 runs / 5,789
assertions / 9 failures / 1 error / 1 skip**. The extra test in bet L's
194-run branch is not on main; its 31 prerequisite/optional skips are not
the skip count of this prepared main run.

Both unfiltered primary runs use, from `gem/`:

```sh
LOWRAIL_STRICT_GATES=1 mise exec ruby@4.0.7 -- rake test TESTOPTS='--verbose --seed=1729'
```

The after-suite at
[`2f7bd66`](https://github.com/thomasklemm/lowrail/commit/2f7bd6602f216d52113a2b8553efb2af929283f3)
finishes in 1,074.60 seconds with **193 runs / 6,303 assertions / 1 failure /
0 errors / 1 skip**. Both logs contain exactly the same 193 test identities.
The sole remaining failure is `BlogProductionTest`'s complete cold-witness
comparison at line 26; the sole skip remains optional Campfire materialization.
Neither is counted as passing coverage.

| Primary unfiltered gate | Runs | Assertions | Failures | Errors | Skips |
|---|---:|---:|---:|---:|---:|
| Fresh unchanged main, documented setup | 193 | 5,789 | 9 | 1 | 1 |
| Fixed test fixtures and exact retained app | 193 | 6,303 | 1 | 0 | 1 |

A separate detached, unchanged `a9a71db` worktree, with its own CLI/native
build and the exact retained app, independently reproduces the same line-26
failure: **1 run / 86 assertions / 1 failure / 0 errors / 0 skips**. Thus the
remaining mismatch is not introduced by the fixture/setup fixes. No stale
source, lock or entropy pins were found: it was the regenerated specimen,
not its certificate, that was wrong. Rust `cargo build --locked` succeeds;
`cargo test --locked` passes all **49 tests** (39 + 2 + 8).

### Classification of every initial failure, error and skip

| Test(s) | Initial result | Classification and disposition |
|---|---|---|
| `BlogProductionTest#test_cold_sealed_admission_does_not_prepare_the_app` | Error: inactive entropy policy has no `workers` | Undocumented prerequisite: a new generation is not the retained fixture. Restoring its exact bytes reaches the **real all-sealed ancestry defect** above; that failure remains red. |
| `BlogProductionTest#test_terminal_completion_distinguishes_pending_jobs_from_drained_cable` | Failure: `app source pin mismatch` | Undocumented retained-fixture prerequisite; source, lock and all runtime entropy pins remain unchanged. |
| `FormScaffoldTest#test_passive_production_token_and_collection_public_artifact` | Failure: `seed-0-off1` exits on the source pin | Same undocumented retained-fixture prerequisite. The real cold, 192+192-pair, native-hit, deopt and continuation gates run after restoring the original specimen. |
| `CompilerTest#test_sealed_build_respects_the_app_locked_prism_grammar` | Failure: local lock cannot find minitest 5.27.0 | Undocumented prerequisite; install the actual Minitest 5 gem, not just minitest-mock. |
| `ARPlansTest#test_scoped_reader_preserves_rows_events_and_runtime_changes` | Failure: cannot activate Minitest after Prism 2 | Real unbundled fixture dependency-order defect. Select the test runner/compatible Prism before build tooling, as a bundled app's resolver would. |
| `ObserveTest#test_definitions_after_boot`; `#test_type_samples_are_bounded`; `#test_suite_passes_with_recorder`; `#test_lightweight_types_only_run_preserves_samples_and_outcomes` | Four failures: Minitest cannot activate; with 5 installed, plugins evaluate both 5 and 6 and crash | Real unbundled fixture dependency-order defect. Load the test runner before Rails chooses Prism. All recorder/type assertions remain intact. |
| `E2ETest#test_late_rails_yjit_enable_reports_drift_and_keeps_fact_checks` | Failure: Minitest cannot activate; with 5 installed, recorded outcome is nil | Same fixture dependency-order defect, **not a JIT-mode defect**: the pre-fix subprocess already reports the correct interpreter→YJIT drift and fallback. |
| `MaterializeCorpusTest#test_campfire` | Skip: optional Campfire corpus absent | Intentional optional skip, unchanged. No Campfire materialization coverage is claimed. |

Additional failures from bet L were reproduced independently rather than
inferred from its totals:

| Test(s) / control | Classification and disposition |
|---|---|
| `FactsTest#test_sorbet_registry_does_not_execute_pending_sigs_or_app_methods` with Sorbet unavailable | Real test-helper defect: `FactsTest` did not include `LowrailTest`. Before: `NoMethodError`; after: named skip in a partial run, explicit prerequisite failure in strict mode. With the declared Sorbet gem installed, the registry test executes normally. |
| `TestCertificateTest#test_natural_generation_releases_pending_once_and_live_resets_do_not_retire`; `#test_real_config_builder_bootsnap_and_method_mutations_retire_stickily`; `#test_active_parent_forks_original_child_with_no_inherited_authority_or_counters`; `#test_actual_parallel_policy_mismatch_refuses_despite_workers1` | Undocumented Bootsnap 1.26.0 prerequisite. Isolating installed gems to Bootsnap 1.18.6 reproduces all four `verification_bootsnap_compiler_unknown` failures. That version lacks the certified `DEFAULT` compiler API; do not widen the runtime certificate. |
| Ordinary `LoaderTest` matrix with only Bootsnap 1.18.6 | 13 runs / 521 assertions / zero failures, errors or skips. Bet L's compiler-policy failures belong to `TestCertificateTest`, not this loader matrix. |

No tests were removed, skipped, weakened, or changed to expect the known
runtime mismatch. No entropy pin was refreshed. The retained source and lock
match the published pins; the source-only archive repack has different bytes
and includes no previously prepared database or storage snapshot.
The setup helper rejects an already generated/wrong fixture and an edited
retained source without overwriting either one; it validates frozen locks.

## Sealed-ancestry runtime refusal (2026-10-22)

The [runtime fix](../decisions-prototype.md#ancestry-changing-delivery-refuses-whole-artifacts-2026-10-22)
keeps the complete cold-witness comparison, all original 193 test identities
(compared against `8009c3b`), and every response/SQL/effect/metadata assertion.
Unsafe-delivery activation assertions now demand explicit whole-artifact
refusal and zero hits, not an accepted ancestry difference. The original
reproduction is **1 run / 86 assertions / 1 failure**; the unchanged full
cold comparison after refusal is **1 run / 270 assertions / 0 failures**.
The intentional optional Campfire skip remains; no assertion/test is removed
or newly skipped. Corpus source/lock/entropy pins are unchanged.

The full strict primary run, seed 1729, finishes in **934.06 seconds** with
**193 runs / 6,792 assertions / 0 failures / 0 errors / 1 skip**. Its executed
identities exactly equal the original inventory, not just its count.
`cargo test --locked` passes **49 tests** (39 + 2 + 8); the release build passes.

Use the same strict command and prepared prerequisites above. Rust checks
must also run under the primary Ruby, because the integration suite invokes
the CLI's Ruby facts collector:

```sh
mise exec ruby@4.0.7 -- cargo test --locked
mise exec ruby@4.0.7 -- cargo build --release --locked
mise exec ruby@4.0.7 -- ruby script/blog-production-verify run .corpus/real-blog-r4 NEW_OUTPUT --entropy-companions
mise exec ruby@4.0.7 -- ruby script/blog-test-certificate APP NEW_DEFAULT_OUTPUT CHROME_BINARY
mise exec ruby@4.0.7 -- ruby script/blog-test-certificate APP NEW_DIRECT_OUTPUT CHROME_BINARY --direct
```

`APP` is a disposable copy of the retained app, not an app/config patch.
Both certificate modes pass with **21 ordinary + 2 browser identities**,
CI unset/1, off/on-cold/on-warm, unchanged eager policy and nonzero optimized
execution in every on cell. Discovery's link ledger explicitly says
`outcome: refused`, `reason: verification_literal_table_observer_unavailable`;
it emits no link files. Form still explicitly refuses. AR/token/collection
authority, mutation, continuation and fork assertions all remain.

The mixed production script intentionally still **exits 1**: raw off/off
entropy is rejected and both declared seed companions are **unexercised**,
although their comparison difference lists are empty and the full cold
witness agrees. Its explicit artifact refusal and zero hits are not an
optimized support claim. Do not change the script's acceptance gate.

Separately, `bench/experiments/sealed_production_check.rb` on the isolated
three-unit form/token/collection artifact **exits 0**. Both seeded full
witnesses match; all **1,843 before / 1,857 after** named framework holders
have identical complete chains in off-A/off-B/on, with neither forbidden
prepend and identical loaded-feature order. Both 192-pair controls, native
50-request coverage and epoch deopt pass. Raw entropy stays rejected.
This checks the still-representative **−15.02%** priced path; no emitted
priced body changed, no allocation screen or reprice was performed.
