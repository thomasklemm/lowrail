---
id: RF1
repo: rails/rails
kind: perf
area: Action View, LookupContext
reviewer: jhawthorn
branch: thomasklemm/lookup-context-star-formats
head: "50b186a64fe3c7696ace01295a88708da1b9635b"
base: main
built_on: "8b77cc819b"
introduced_by: 35661
depends_on: []
tracker: []
stacked_on:
alternative_of:
evidence: [bench/upstream/rf1]
impact: "Every request whose Accept is */* (curl, k6, wrk, health checks, most HTTP libraries; browsers and text/html clients don't) to a controller that renders: LookupContext#formats= expanded */* to all 36 registered MIME symbols and validated each, 3.5% of a minimal JSON request interpreted and 4.5% under YJIT and ZJIT (docs/upstream/rails-request-floor-2026-11-30.md). Census workloads send text/html, so census reach is about 0. Path runs on Rails main and Ruby master."
rank: 3
risky: false
state: built
pr:
note: "2026-11-30: built on main 8b77cc819b. Accepted boundary outside the contract, kept out of the body: an app that sets ActionView::Base.default_formats itself to a symbol that isn't a registered MIME type no longer gets ArgumentError on */* requests (Action Dispatch keeps default_formats equal to Mime.symbols, also after late registration and unregistration; GitHub code search finds no setter outside copies of Rails' own tests). An Array subclass passed as formats sees one more uniq! on the internal dup; the caller's Array is untouched."
ownership: {date: 2026-11-30, checked: ["open PRs cross-referencing #35661","open PRs naming formats= that change actionview/lib/action_view/lookup_context.rb"], hits: ["names formats=, changes its file (22 open PRs name it): rails/rails#39476 (PR, open, tenderlove): Remove HTML fallback for JS requests"]}
passes: []
---

# Validate only the requested formats when expanding */*

`LookupContext#formats=` replaces `*/*` with the default formats, which are the registered MIME symbols, and then validates every value. So each request that accepts `*/*`, as curl, HTTP libraries and health checks send, checks all 36 default formats against the registry before rendering.

This validates the formats the caller passed before adding the defaults. Action Dispatch keeps the defaults equal to the registered symbols, so they are valid by construction; explicit formats are checked as before, with the same error message.

BENCH_TABLE

## For Thomas

Before: `self.formats = ["*/*"]` (what every rendering controller does for `Accept: */*`) became a 36-element Array of every registered MIME symbol, and `Template.validate_formats` checked each one with `Mime::Mimes#valid_symbols?`. After: the requested formats (without `*/*`) are de-duplicated and validated first, then the defaults are appended and the list de-duplicated again, giving the identical Array. Safe because the defaults come from `Mime.symbols`, which Action Dispatch keeps in sync on every registration; the only input that behaves differently is an app that sets `ActionView::Base.default_formats` to an unregistered symbol, which on main raises on every `*/*` request.
