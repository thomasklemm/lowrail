---
id: AVC1
repo: rails/rails
kind: fix
area: Action View collection caching
thread: T-01a2d64d-638c-739b-8b97-a6836092e721
base: main
state: held
impact: "A cached partial rendered for two versions of one row can serve stale content to a later request for the current row alone. Reproduced with MemoryStore on 8.1.4.1 and main."
evidence: [bench/upstream/cmn1/collection_versions.rb]
note: "2027-01-02: separate from CVW1 and CMN1. No patch. Check duplicate fragments, versioned names and warm reads before choosing a fix."
---

# Keep cached collection partials with their record versions

On Rails main `5c688a301d`, a cold render of `[current, old]` gives `oldold` instead of `newold`.
Rendering `[current]` next gives `old`. Reversing the order reverses the error. Two copies of the same
instance work. Run `collection_versions.rb` with the Rails libraries on the load path and SQLite installed.

`collection_by_cache_keys` collapses equal fragment keys before `read_multi`. Its Hash retains the first
key but replaces the item with the last one. Action View writes with `write_multi`, bypassing `fetch_multi`.
