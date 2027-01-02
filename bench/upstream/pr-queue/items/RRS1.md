---
id: RRS1
repo: rails/rails
kind: fix
area: Action Dispatch routing redirects
thread: T-01a2d64d-638c-739b-8b97-a6836092e721
base: main
state: held
impact: "Two routes sharing redirect options register different statuses on main and 8.1.4.1. Frozen options stop route drawing."
evidence: [bench/upstream/forgotten-places-1230/rds1-20270102.tar.xz]
note: "2027-01-02: reproduced independently of RDS1. No patch. Check how OptionRedirect retains the caller's options before changing extraction."
passes: []
---

# Preserve the redirect status across route definitions

## For Thomas

With `opts = { status: 308 }`, two routes using `redirect('/new', opts)` respond with 308 and 301. With `redirect(path: '/new')` written as a shared options hash, freezing that hash raises even without a status. `router.rb` exercises both forms through Rack.
