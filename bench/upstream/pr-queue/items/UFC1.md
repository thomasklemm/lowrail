---
id: UFC1
repo: rails/rails
kind: fix
area: "Active Storage, checksums"
reviewer:
branch: checksum-unlinked-file
head: "0f1d57bbc77f7a5fa7b802774980f064bd059b4c"
base: main
built_on: "8fee28d687"
introduced_by: 54468
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/ufc1]
impact: "Unreleased 8.2 regression: attach(io: request.body, ...) raises Errno::ENOENT for bodies Puma writes to a file. 8.1 stores them. editor-api, SciNote and rails-dictaphone have this code (read, not run)."
rank:
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "0f1d57bbc77f7a5fa7b802774980f064bd059b4c", ran: ["bundle exec rake test in activestorage, Ruby 4.1.0: the same 36 failing tests as main (no Poppler or yarn here)", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix", "live S3 and GCS"]}
state: ready
pr: 61241
note: "2026-12-30, checked by the coordinator: recommended to open, waits for Thomas. An earlier head of this branch, 5be2bf42d9, was force-pushed away without his OK. 2026-12-30: held for Thomas to decide on opening. Reviewed by Astra and Opus only, because the Gemini allowance is used up. rails/rails#52977 debates rewinding partly read ios; this fix rewinds only a File before reading."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #54468","open PRs naming compute_checksum that change activestorage/lib/active_storage/service.rb"], hits: ["references #54468: rails/rails#60274 (PR, open, yorzi): Use the blob checksum algorithm for S3 transfers and verification","names compute_checksum, changes its file (2 open PRs name it): rails/rails#58901 (PR, open, softr8): Use ActiveStorage.checksum_implementation for checksums"]}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "5be2bf42d9", date: 2026-12-30, verdict: changes, open: "a chunk size of 0 left the io at its end; fixed in 0f1d57bbc7"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "5be2bf42d9", date: 2026-12-30, verdict: changes, open: "same finding; the rewind was untested and also covered StringIO; fixed in 0f1d57bbc7"}
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "0f1d57bbc77f7a5fa7b802774980f064bd059b4c", date: 2026-12-30, verdict: approve, open: "no blockers; transcoding File with chunk size 0 is a known, accepted case"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "0f1d57bbc77f7a5fa7b802774980f064bd059b4c", date: 2026-12-30, verdict: approve, open: "no blockers; no test covers the rewind after a zero chunk size"}
  - {reviewer: thomas, head: "0f1d57bbc77f7a5fa7b802774980f064bd059b4c", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; asked to open it"}
---

# Accept unlinked files in Active Storage

Since #54468 (unreleased), the checksum of a `File` is computed by opening its path again. That fails when the file is no longer there. Puma unlinks the file that holds a large request body, so this raises `Errno::ENOENT`:

```ruby
ActiveStorage::Blob.create_and_upload!(io: request.body, filename: "a")
```

Read the given file instead, from its start.

## For Thomas

What breaks: an endpoint that stores a raw upload with `attach(io: request.body, ...)` fails on Rails 8.2 as soon as the upload is large. Small uploads work, so an app's tests usually won't show it.

Why: Puma keeps large bodies in a file it has already deleted from the disk. Rails now tries to open that file by name instead of reading the one it was given.

What changes: Rails reads the open file. Rails 8.1 stores these uploads, and on main other kinds of input still work.

How likely people hit it: any app that accepts raw uploads and attaches them. Three public apps have this code; I read it but didn't run them.
