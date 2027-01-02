---
id: FP5
repo: rails/rails
fork: thomasklemm/rails
kind: fix
area: Action Controller redirects
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
branch: keep-redirect-options
head: "3ea3b7d732bb350661d702b3ea5238b9185a8ba7"
base: main
built_on: "d0b049e3135e607a48c359957869917320914601"
impact: "Only the first redirect sets the shared notice on main and 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/reuse.rb, bench/upstream/forgotten-places-1230/redirects.rb, docs/upstream/forgotten-places-1230.md, bench/upstream/forgotten-places-1230/routing-cache-20270102.tar.xz, bench/upstream/forgotten-places-1230/fp5-redirect-20270102.tar.xz, bench/upstream/forgotten-places-1230/fp5-scope-20270102.tar.xz]
rank: 5
risky: true
contributing: "Read CONTRIBUTING and template. One change, explain why, failing regression test, no CHANGELOG for minor fixes. No CLA, sign-off or AI disclosure requested there. No AI_POLICY found."
ci: {head: "3ea3b7d732bb350661d702b3ea5238b9185a8ba7", ran: ["cd actionpack && PARALLEL_WORKERS=2 BUNDLE_GEMFILE=$PWD/../../ControllerGemfile bin/test (component bundle, 4689 tests, no skips)", "rubocop _1.90.0_ actionpack/lib/action_controller/metal/{flash,redirecting}.rb actionpack/test/controller/redirect_test.rb"], skipped: ["Full Rails bundle and hosted Buildkite not run."]}
state: held
pr:
note: "2027-01-02: do not open either head. The fork patch loses singleton to_h and can allow redirects its parent rejects. Local e16cd0f044 on URL1 fixes both but can put flash values into Location via shared options. String-only copies make reuse depend on the destination type. For an independent literal path and plain options hash, redirect_to path, **options works on main. Do not share that hash with URL generation."
ownership: {date: 2026-12-30, checked: ["open PRs naming redirect_to that change actionpack/lib/action_controller/metal/flash.rb, actionpack/lib/action_controller/metal/redirecting.rb"], hits: ["names redirect_to, changes its file (13 open PRs name it): rails/rails#60749 (PR, open, candrawana): Set the redirect status before the body in `redirect_to`","names redirect_to, changes its file (13 open PRs name it): rails/rails#53056 (PR, open, tjefferson08): Deprecate calling `redirect_to` with bad status","names redirect_to, changes its file (13 open PRs name it): rails/rails#59728 (PR, open, yykamei): Document per-controller allowed_redirect_hosts","names redirect_to, changes its file (13 open PRs name it): rails/rails#45393 (PR, open, jonathanhefner): Add `redirect_code_for_unsafe_http_methods` config","names redirect_to, changes its file (13 open PRs name it): rails/rails#44976 (PR, open, jonathanhefner): Add `redirect_through` for multi-redirect workflows"]}
passes:
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "3fbd5c21e600bd4911c345115b95e5750368af8e", date: 2026-12-30, verdict: changes, open: "flash.clear left the session populated. Replace it with @request.reset_session."}
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "c2810c2fabc555c81f540ac3f11c309f43d77c5a", date: 2026-12-30, verdict: approve, open: "Confirmed exact replacement and body. Independently dropping each of the four options fails. Verified examples, URL generation and API path. No blockers."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "c2810c2fabc555c81f540ac3f11c309f43d77c5a", date: 2026-12-30, verdict: approve, open: "Opus 5.6 checked exact body, isolated requests, defaults, host protection and API, 12780 cases per side and focused tests. No blockers."}
  - {reviewer: astra, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "3ea3b7d732bb350661d702b3ea5238b9185a8ba7", date: 2026-12-30, verdict: approve, open: "Approved bracket read, explicit presence check, supported options and exact revised body."}
  - {reviewer: opus, orb: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c, head: "3ea3b7d732bb350661d702b3ea5238b9185a8ba7", date: 2026-12-30, verdict: approve, open: "Opus 5.6 approved revised body and head. Compared base, guarded and bare reads across 12780 cases. Only the bare read permitted additional off-site redirects."}
  - {reviewer: thomas, head: "3ea3b7d732bb350661d702b3ea5238b9185a8ba7", date: 2026-12-30, verdict: approve, open: "saw what breaks and the commit link; approved opening it when a slot frees up; saw the previous head and was told that one line would still be simplified"}
  - {reviewer: astra, orb: T-01a2d64d-638c-739b-8b97-a6836092e721, head: "3ea3b7d732bb350661d702b3ea5238b9185a8ba7", date: 2027-01-02, verdict: changes, open: "fp5_check.rb redirects to /posts/1.json on the parent and /posts/1 here, without :use_route."}
  - {reviewer: opus, orb: TU-035PNGR6MJjx6EBWe60Vo1, head: "e16cd0f044134c14bcac0ee1006379d85d625304", date: 2027-01-02, verdict: approve, open: "Local replacement on URL1 and stacked template only."}
  - {reviewer: neon, orb: TU-035PNGR6YO6AMCoeSHZgUy, head: "e16cd0f044134c14bcac0ee1006379d85d625304", date: 2027-01-02, verdict: approve, open: "Local replacement on URL1 and stacked template only."}
  - {reviewer: astra, orb: T-01a2d64d-638c-739b-8b97-a6836092e721, head: "e16cd0f044134c14bcac0ee1006379d85d625304", date: 2027-01-02, verdict: changes, open: "The 4,240 pairs pass but proc_same and shared_child add flash contents to the query. Keep held."}
  - {reviewer: astra, orb: TU-035POb0ruCiCUFgKznRBrg, head: "e16cd0f044134c14bcac0ee1006379d85d625304", date: 2027-01-02, verdict: changes, open: "A permitted external redirect can receive flash values on the first request. Direct identity checks cannot cover a Proc deriving a new hash."}
---

# Preserve options passed to redirect_to

With an options constant, only the first request sets the notice:

```ruby
REDIRECT_OPTIONS = { notice: "Saved", flash: { undo: true } }

def update
  redirect_to posts_path, REDIRECT_OPTIONS
end
```

`redirect_to` deletes the flash entries from the caller's hash. It also consumes `allow_other_host` and a `status` passed in the URL hash. Extract the flash and status from copies and read `allow_other_host` without deleting it.

## For Thomas

Flash passes a copy, but API controllers go straight to Redirecting. `key?` keeps a hash default from granting permission to redirect off-site. Only duplicate URL hashes, leaving strings, records and procs alone. See the linked search for FP11, a separate `head` issue.
