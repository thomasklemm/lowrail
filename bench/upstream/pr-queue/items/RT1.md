---
id: RT1
repo: setdef/RatatuiRuby
kind: fix
area: ext/ratatui_ruby/Cargo.lock (rb-sys crate)
reviewer:
branch:
head:
base: stable
built_on:
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/gem-differential/runs/compare-v4.0.10-master-a1a9f45587.json]
impact: "ratatui_ruby 1.5.2 (76,875 downloads, 11 reverse dependencies) does not compile on Ruby 4.1: its Cargo.lock pins the rb-sys crate at 0.9.123, whose bindgen fails on the incomplete `struct rb_matchext_struct`; rb-sys >= 0.9.128 builds (ruby-4.1-ecosystem.md). There is no precompiled 4.1 binary, so every install on 4.1 builds from source. In the gem differential it only blocks sidekiq's optional `:tui` Gemfile group, so sidekiq's suite cannot install on master."
rank: 3
risky: false
state: superseded
pr:
note: "2026-12-30: trunk e5e89692ed2e already locks rb-sys 0.9.130 and magnus 0.9.3; stable 1.5.2 still locks rb-sys 0.9.123, so the update is unreleased and a native build remains unverified."
ownership: {date: 2026-11-27, checked: ["setdef/RatatuiRuby issues and PRs (4.1, rb_matchext, rb-sys)", "Lowrail ledger"], hits: []}
passes: []
---

# Build with rb-sys >= 0.9.128 so the extension compiles on Ruby 4.1

Not written: the item is held.
