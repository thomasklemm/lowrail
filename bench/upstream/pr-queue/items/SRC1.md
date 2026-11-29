---
id: SRC1
repo: slack-ruby/slack-ruby-client
fork: thomasklemm/slack-ruby-client
kind: fix
area: Slack::Messages::Message (lib/slack/messages/message.rb), gemspec hashie dependency
reviewer: dblock
branch: thomasklemm/message-disable-warnings
head: "335beb99424b4bc19972c11149af99d36df14b41"
base: master
built_on: "0f1757ebd8"
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "With hashie 6.0.0 (2026-11-11), which the unconstrained gemspec resolves on Ruby 3.0 and newer, Slack Web API responses containing conflicting keys such as a file's size log Hashie's key conflict warning again: Message silenced it by overriding the private log_built_in_message, which hashie 6.0.0 renamed. slack-ruby-client has 96M downloads. The fix also calls Hashie's public disable_warnings, keeps the override for hashie before 6.0.0, and requires hashie 3.5.6: on 3.5.3 to 3.5.5 the call would break defining a subclass of Message in a Ractor."
evidence: [bench/upstream/slack_hashie6]
rank: 1
risky: false
state: built
pr:
note: "2026-11-29, Thomas decided: raise the hashie floor to 3.5.6 in the gemspec, so 3.5.3 to 3.5.5, where the head broke a Message subclass defined in a Ractor, no longer resolve; keep the two plain lines (disable_warnings and the old override with its comment); no version check in the class body. New head 335beb9942. Nothing else in the repo pins hashie. Rerun on Ruby 3.0.7, 3.4.7 and 4.0.9 with hashie 3.5.6, 4.0.0, 4.1.0, 5.2.0 and 6.0.0 (19 cells with 3.5.7, 3.6.0, 5.0.0 and 5.1.0 on 3.4.7): head suites 0 failures, 0 differential rows differ before 6.0.0, only the warning count on 6.0.0, the Ractor subclass case the same on both in every cell, and no case where master works and the head fails. Two cases where master raises and the head returns the message, which Thomas judged (2026-11-29) within a bugfix PR's contract because no working caller changes, kept out of the body unless a reviewer asks: a frozen subclass of Message given a conflicting key (hashie 3.5.6 to 6.0.0), and Message.new with a conflicting key in a Ractor (hashie 3.5.6 to 3.6.0 on Ruby 3.4 and 4.0). Hashie 3.5.6 and later still copy the setting into subclasses; there a subclass defined in a Ractor already raises on master, which is why the body says the call would break it on 3.5.3 to 3.5.5 only. Earlier, 2026-11-28, after the second passes on 66b1ec68dd: Astra approves; thermos-sol asks for changes (P2: a Message subclass defined in a non-main Ractor raises on hashie 3.5.3 to 3.5.5 with Ruby 3.4 and 4.0, where master works; reproduced by the builder). Not opened. The choice between accepting the case, gating disable_warnings on hashie 6 (candidate in the record, not pushed) and a higher floor is with Thomas. Earlier: 2026-11-28: a clear bugfix PR, no ticket (Thomas). New head 66b1ec68dd after Astra's changes verdict on dfbf7013bf (R1 Ractor on Ruby 3.0.7 with hashie 3.5.3/3.5.4, R2 selective disable_warnings and quiet on hashie 4.0.0 to 5.2.0, R3 impact wording; R1 and R2 reproduced by the builder): the old no-op override stays next to disable_warnings, so hashie before 6.0.0 behaves as on master (0 differential rows differ) and the body needs no boundary sentence; impact narrowed. The hashie floor is 3.5.2 again, the builder's decision (record, Why the override stays). Still different before 6.0.0, master raises and the head does not: a frozen subclass given a conflicting key (hashie 3.6.0 to 5.2.0). The problem was introduced by hashie commit 9f7c514 (hashie 6.0.0), which renamed the private method; introduced_by stays empty because it names commits of this repo."
ownership: {date: 2026-11-29, checked: ["open PRs naming to_s that change .spellcheck.txt, CHANGELOG.md, lib/slack/messages/message.rb, slack-ruby-client.gemspec"], hits: []}
passes:
  - {reviewer: astra, head: "dfbf7013bfaf7abf982a09ef29d732e6b452de71", date: 2026-11-28, orb: T-01a2221b-8e76-742f-8bca-1918a5fb40a4, verdict: changes, open: "R1 Ruby 3.0.7 with Hashie 3.5.3/3.5.4 gains a Ractor::IsolationError; R2 selective-warning subclasses can warn or raise through a logger on Hashie 4-5.2 and need disclosure if retained; R3 impact's universal warning trigger is false. Retaining the original legacy no-op alongside disable_warnings fixed R1/R2 in isolated probes; do not add a new underscore-helper override. See Astra section and astra-SRC1-dfbf701.tar.gz."}
  - {reviewer: thermos-sol, head: "dfbf7013bfaf7abf982a09ef29d732e6b452de71", date: 2026-11-28, orb: T-01a2221b-855f-7661-a87e-59f64efb922f, verdict: changes, open: "P2: reproduced Astra's Ruby 3.0/Hashie 3.5.3 Ractor exception; retain the original legacy no-op alongside disable_warnings. P2: selective settings on Hashie 4-5 can now warn or raise through a custom logger; disclose in body/README if retained, or restore the old hook. P3: qualify impact's every-method-key claim. Keep the 3.5.3 floor; no underscore-hook override. Repros and raw runs in the record/archive."}
  - {reviewer: astra, head: "335beb99424b4bc19972c11149af99d36df14b41", date: 2026-11-28, orb: T-01a2221b-8e76-742f-8bca-1918a5fb40a4, verdict: approve, open: "None. R1/R2/R3 closed by independent reruns; 3.5.2 is the right floor with the legacy override retained, including on Ruby 2.7. No new failing operation found; known exception-removal improvements remain. No upstream Ractor-only test required without an old-dependency CI cell. Changed claims and compatibility comment verified; 620 remains apparent next. See second-pass section and astra-SRC1-66b1ec6.tar.gz."}
  - {reviewer: thermos-sol, head: "335beb99424b4bc19972c11149af99d36df14b41", date: 2026-11-28, orb: T-01a2221b-855f-7661-a87e-59f64efb922f, verdict: changes, open: "P2: defining a Message subclass inside a Ractor succeeds on master but raises IsolationError on this head with Ruby 3.4.7/Hashie 3.5.3 and Ruby 4.0.9/Hashie 3.5.3-3.5.5. The inherited true flag makes Hashie write class state in the worker. A scratch-only load-time Hashie 6+ gate restores all four cells and keeps the warning fix; reconsider the now-unnecessary API floor with that fix. Original Ractor/selective-warning findings and impact wording are fixed. No underscore-hook override. Repros, 24 full head suites and 25 extended comparisons in the record and thermos-sol-SRC1-66b1ec6.tar.gz."}
  - {reviewer: astra, head: "335beb99424b4bc19972c11149af99d36df14b41", date: 2026-11-29, orb: T-01a2221b-8e76-742f-8bca-1918a5fb40a4, verdict: changes, open: "F1: a custom inherited hook that freezes the child before super works on master but now raises FrozenError, including Hashie 6 and a nonconflicting ok key. Reproduced in 46 paired cells; no downstream application found. Calling super before freezing fixes the caller. The decided two-line design needs explicit acceptance of this narrow boundary or reconsideration to meet the universal no-new-failure goal. Ordinary warning fix, floor and 61-cell matrix otherwise verified. Earlier 2026-11-28 passes were incorrectly relabeled from 66b1ec6 to this head; restore their original head fields. See third Astra section and astra-SRC1-335beb9.tar.gz."}
---

# Fix Hashie 6 key conflict warnings for Slack::Messages::Message

With Hashie 6.0.0, a response with a key that is also a method name, such as a file's `size`, logs a warning again:

```ruby
Slack::Messages::Message.new('file' => { 'size' => 1 })
# WARN -- : You are setting a key that conflicts with a built-in method Slack::Messages::Message#size defined in Hash. This can cause unexpected behavior when accessing the key as a property. You can still access the key via the #[] method.
```

`Message` has silenced this since #132 by overriding Hashie's private `log_built_in_message`. Hashie 6.0.0 renamed that method (hashie/hashie#639), so the override is no longer called.

This also calls `disable_warnings`, Hashie's public setting for this, and keeps the override for Hashie before 6.0.0. The gemspec, which had no constraint, now requires Hashie 3.5.6: on 3.5.3 to 3.5.5 the call would break defining a subclass of `Message` in a Ractor, because they copy the setting into the subclass.
