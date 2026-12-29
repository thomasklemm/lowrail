---
id: RDX5
repo: Shopify/rubydex
fork: thomasklemm/rubydex
kind: fix
area: file listing
reviewer: 
branch: index-explicit-files
head: "ce02464783"
base: main
built_on: "c7d71c99fc"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "files passed explicitly (bin/rails, Rakefile) are indexed whatever their extension, so constants used only from scripts get references"
rank:
risky: false
state: ready
pr: 1115
note: "2026-12-29: reviewed again, left unchanged. All seven open PRs together pass the Rust (1168 lib tests) and Ruby suites on b5f102a2, Ruby 4.0.9. Pushed to the PR branch with the approved body 2026-11-30. Round 3: both approve ce02464783. Round 2 (2026-11-30): ce02464783 deletes the listing.rs comment, nothing else. Needs a round-3 confirm from both. Round 1 (2026-11-30): changes, comment only. 109eef36e0 deletes the comment and drops the Amp trailer. Needs a confirm on that head and the body. Opened 2026-11-30T09:10:23Z outside the queue, from a thread working on a private app, before Lowrail tracked it (item added 2026-11-30). Known on the opening head: an Amp-Thread-ID trailer on the commit, and body numbers and examples from that private app; both to be removed in the next head and body. Maintainer CI approval pending."
ownership: {date: 2026-11-30, checked: ["open PRs naming handle_file, send_path, run, collect_explicit_files_without_an_indexable_extension that change rust/rubydex/src/listing.rs"], hits: ["names run, changes its file (16 open PRs name it): Shopify/rubydex#1064 (PR, open, marcoroth): Index ERB documents","names run, changes its file (16 open PRs name it): Shopify/rubydex#961 (PR, open, rafaelfranca): Implement initial complexity analysis pass and CLI command"]}
evidence: [bench/upstream/rubydex_reviews/round2, bench/upstream/rubydex_reviews/round3]
passes:
  - {reviewer: thermos-sol, orb: "T-01a22be2-19a2-77cc-8e40-4062f07907e5", head: "3423524953", date: 2026-11-30, verdict: changes, open: "comment only: delete listing.rs:264 narration; behaviour verified (.rbs stays RBS, ERB not preprocessed, symlinks, dedup, errors); body premise 'parsed as Ruby' corrected"}
  - {reviewer: astra, orb: "T-01a22be2-2154-7483-8e3f-acda183181c8", head: "3423524953", date: 2026-11-30, verdict: changes, open: "comment only; projections unchanged, explicit scripts match index_source oracles"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "109eef36e0", date: 2026-11-30, verdict: changes, open: "comment only: production narration at listing.rs:64 must go (DECISIONS); no functional defect; explicit scripts +23 constants +35 methods"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "109eef36e0", date: 2026-11-30, verdict: approve, open: "code and body verbatim; directory corpus unchanged"}
  - {reviewer: thermos-sol, orb: "T-01a22c09-755b-75d7-b1a5-f2463a63012e", head: "ce02464783", date: 2026-11-30, verdict: approve, open: "comment removed; directory corpus identical, explicit scripts as before"}
  - {reviewer: astra, orb: "T-01a22c09-816c-764e-a113-9958ca991179", head: "ce02464783", date: 2026-11-30, verdict: approve, open: "file, API, workspace and CLI behaviour unchanged"}
  - {reviewer: astra, orb: "T-01a2c1e5-ae55-70a9-9ba4-cb865b78b93e", head: "ce02464783", date: 2026-12-29, verdict: nits, open: "GPT-6.3 Astra; code, title, body and commit message; optional handle_file simplification not taken"}
  - {reviewer: skeptic, orb: "T-01a2c1e5-bd75-7682-a34b-5b62f083e651", head: "ce02464783", date: 2026-12-29, verdict: approve, open: "Gemini 4 Neon"}
  - {reviewer: thomas, orb: "T-01a22bdb-9859-7379-ab61-73a7358cb1c9", head: "ce02464783", date: 2026-12-29, verdict: approve, open: "blanket approval in the owning thread for updates, titles, bodies and force-pushes once the reviewers approve"}
---

# Index explicitly passed files without a Ruby extension

Explicit files were filtered by extension before indexing. `Graph#index_all(["bin/console"])` therefore skipped a Ruby script without reporting an error, and constants used only by that script looked unused.

Files passed explicitly are now indexed whatever their extension, while walking a directory still filters by extension. Parser selection is unchanged: `.rbs` files use RBS and other files Ruby, so templates are not preprocessed. `Graph#workspace_paths` only passes directories and files with indexable extensions, so `index_workspace` is unchanged.

## For Thomas

Body as opened (replaced by the text above once both reviewers confirm it):

> `collect_file_paths` applied the extension filter to every file, including files passed directly. So `Graph#index_all(["bin/rails"])` indexed nothing and reported no error. Constants used only from scripts like `bin/rails`, `bin/setup` or a `Rakefile` then had no references.
>
> A file passed explicitly is now indexed whatever its extension, and walking a directory still filters by extension. `Graph#workspace_paths` only passes directories and files with indexable extensions, so `index_workspace` is unchanged.
>
> On a Rails app that indexes its `bin/*` Ruby scripts this removed 8 false dead code candidates, such as modules only called from `bin/` scripts.
