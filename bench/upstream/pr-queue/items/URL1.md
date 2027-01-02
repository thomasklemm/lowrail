---
id: URL1
repo: rails/rails
kind: fix
area: Action Dispatch URL generation
thread: T-01a2d65f-f3d9-75a7-b67f-82028dc3df53
base: main
state: held
impact: "url_for and redirect_to raise on a frozen options hash on main and 8.1.4.1. Reusing a named route can send the second request to the current action."
evidence: [bench/upstream/forgotten-places-1230/routing-cache-20270102.tar.xz]
note: "2027-01-02: local only. Code and revised text approved. Check ownership and test on current main before opening ahead of FP11 and FP5."
passes:
  - {reviewer: opus, orb: TU-035PNGR6MJjx6EBWe60Vo1, head: "09f5fa3adc545e19af364c924afc2f1ddb6b4ae0", date: 2027-01-02, verdict: approve, open: "Local code and URL.body"}
  - {reviewer: neon, orb: TU-035PNGR6YO6AMCoeSHZgUy, head: "09f5fa3adc545e19af364c924afc2f1ddb6b4ae0", date: 2027-01-02, verdict: approve, open: "Local code and URL.body"}
  - {reviewer: astra, orb: TU-035PNYIgo5fp1lvV8a70V0, head: "09f5fa3adc545e19af364c924afc2f1ddb6b4ae0", date: 2027-01-02, verdict: approve, open: "Code and revised body stating the key? and delete boundary. A custom delete alone that converts symbols to strings can change the route."}
  - {reviewer: opus, orb: TU-035POFpS2sBBnGUcuAFmw5, head: "09f5fa3adc545e19af364c924afc2f1ddb6b4ae0", date: 2027-01-02, verdict: approve, open: "Revised title and body, including the custom hash boundary. Code unchanged since the earlier approval."}
---

# Preserve the named route in options passed to url_for

With `get "/posts/:id", to: "stories#show", as: :post`, calling `url_for({ action: "show", id: 1 }.freeze)` in `StoriesController` raises `FrozenError`, and so does `redirect_to` with that hash. `url_for` calls `delete(:use_route)` even when the key is absent.

Reusing `options = { use_route: "post", id: 1, only_path: true }` also loses the named route. From `/publish`, the first call returns `/posts/1` and the second `/publish?id=1`.

Extract the route from a mutable copy only when the options have `:use_route`. Checking before symbolizing keys keeps `"use_route"` in the query for a plain hash and still selects the named route for permitted parameters. For custom hashes, `key?` and `delete` must agree on whether `:use_route` is present.
