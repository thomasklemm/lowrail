---
id: RHM1
repo: rails/rails
kind: fix
area: "Action Pack, request host"
reviewer:
branch: request-host-copy-5
head: "9eacc4e1256402c86b5deb0ce6f5c03305a33dcd"
base: main
built_on: "8fee28d687"
introduced_by: 59104
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c681-7d85-734f-9de1-aa6d564afe98
evidence: [bench/upstream/rhm1]
impact: "Unreleased 8.2 regression: editing the String returned by request.host changes the request, so redirects and URLs go to the edited host. Two public library apps append the port to it."
rank: 2
risky: false
contributing: "Rails: one change per PR; a message that explains what and why; tests that fail without the change; no CHANGELOG for a minor fix of an unreleased regression"
ci: {head: "9eacc4e1256402c86b5deb0ce6f5c03305a33dcd", ran: ["bundle exec rake test in actionpack, Ruby 4.1.0: 0 failures", "bundle exec rubocop on the changed files"], skipped: ["the other frameworks", "the other Ruby versions of the CI matrix"]}
state: ready
pr: 61252
note: "2026-12-30: Thomas told us to open it. Waits for a free slot, because GitHub allows 15 open Rails PRs per author. Reviewed by Astra and Opus only, because the Gemini allowance is used up. Looked left and right: the other request readers and memos of 59104; raw_host_with_port can still be edited, as on 8.1 for a plain Host header, and no caller doing so was found. request.host still ignores a Host header changed after the first read; 8.1 follows it, and port ignores it on both. Dropping the memo is the fallback if a real caller appears (8b21143126)."
ownership: {date: 2026-12-30, checked: ["open PRs cross-referencing #59104","open PRs naming host that change actionpack/lib/action_dispatch/http/url.rb"], hits: ["names host, changes its file (42 open PRs name it): rails/rails#60369 (PR, open, gmcgibbon): Anchor three value-matching regexps to the whole string","names host, changes its file (42 open PRs name it): rails/rails#49623 (PR, open, akhilgkrishnan): Show warning if the url host option contains the protocol","names host, changes its file (42 open PRs name it): rails/rails#42520 (PR, open, aka47): Add top level rails application url"]}
passes:
  - {reviewer: astra, orb: TU-035Nl8KteH2WL0X22mEyex, head: "9eacc4e1256402c86b5deb0ce6f5c03305a33dcd", date: 2026-12-30, verdict: approve, open: "host ignores a header replaced after the first read, as main does"}
  - {reviewer: opus, orb: TU-035Nl8N8Mc0pz4wE5s8RB1, head: "9eacc4e1256402c86b5deb0ce6f5c03305a33dcd", date: 2026-12-30, verdict: approve, open: "same; the host memo itself is untested because each call returns a copy"}
  - {reviewer: thomas, head: "9eacc4e1256402c86b5deb0ce6f5c03305a33dcd", date: 2026-12-30, verdict: approve, open: "saw what breaks, who can hit it, the commit link and the recommendation; told us to go with it"}
---

# Don't let changes to `request.host` change the request

Since #59104 (unreleased), `request.host` is memoized. When there is no port, it is the value of the `Host` header itself, so code that edits the returned String now changes the request:

```ruby
host = request.host
host.sub!("www.", "")
redirect_to posts_path # goes to example.com, not www.example.com
```

Return a copy of the memoized host. That is one allocation per call; 8.1 made two to five.

## For Thomas

What breaks: code that takes the host name of a request and edits it in place, for example to drop "www." or add a port. On main that silently changes the request itself, so the next redirect or link goes to the wrong address.

Why: Rails now remembers the host name and hands out the same text object every time.

What changes: Rails still remembers it, but hands out a copy.

How likely people hit it: moderate, and nobody sees an error. Two public library apps, cul/ldpd-scv and sul-dlss-deprecated/EEMs, append the port this way; I ran those lines, not the apps. I found no actively maintained public app that does it.
