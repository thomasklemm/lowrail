# RHM1: editing the result of `request.host` changes the request

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 9eacc4e125 (fork branch `request-host-copy-5`), 2026-12-30, Ruby 4.1.0.

**What breaks:** `request.host.sub!("www.", "")` or `request.host << ":3000"` changes `request.host`, and without a port the `Host` header too.
`redirect_to posts_path` then goes to the edited host. With a frozen header the edit raises `FrozenError`.

**Ordinary code that hits it:** a filter or helper that edits the host in place. cul/ldpd-scv and sul-dlss-deprecated/EEMs contain
`host = request.host; host << ":#{request.port}"` next to a second read of `request.host`; those lines were run, the apps were not.
No actively maintained public app was found.

**Cause:** rails/rails 59104 (cae7a53f7b) memoizes the host. Its description says nothing in the framework changes the String; it doesn't consider apps.

**Fix:** return a copy, keep the memo. Objects per repeated read (without a port, with one, forwarded): 8.1 2/4/5, main 0/0/0, fix 1/1/1.

**Differences from 8.1 that stay:** `request.host` ignores a header replaced after the first read, as `port` does on 8.1 too. Editing
`raw_host_with_port` changes a forwarded host; on 8.1 it already changed a plain `Host` header. No caller of either was found.

**Looked left and right:** the other readers and memos of 59104. Only the host-derived ones regressed.

**Reviews:** Astra and Opus approve 9eacc4e125. An earlier head without the memo (8b21143126) was approved by Astra and rejected by Opus as
broader than the bug; both approve the smaller one. Neon is out: Gemini allowance used up.

[host.rb](host.rb), [host_alloc.rb](host_alloc.rb) and their [outputs](runs). The full Action Pack suite passes.
