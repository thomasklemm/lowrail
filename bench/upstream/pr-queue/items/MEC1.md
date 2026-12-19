---
id: MEC1
repo: rails/rails
kind: perf
area: Active Support, Messages::Rotator#read_message
reviewer:
branch:
head:
base: main
built_on: "e2123ef5d684c70f315688b3634c5d1ef99f3b82"
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/mec1]
impact: "60 of 71 workloads decrypt and encrypt one session each. No fallback hits. Even a success-only inline control projects to 0.015% of blog GET article on Ruby 4.0.10 YJIT."
rank: 40
risky: false
state: held
pr:
note: "2026-12-19: parked at pricing. The small helper control costs more on YJIT. Setup is already covered by 59086; skipping a write changes the response."
ownership: {date: 2026-12-19, checked: ["open issues and PRs on MessageEncryptor, message_encryptor, messages/rotator, read_message and cookies"], hits: ["59086 cache jar encryptors and verifiers", "59177 CBC deprecation", "59051 encoding", "60004 invalid input", "60433 pending writes"]}
passes: []
---

# Price message rotation on cookie reads

[Caller correction, operation counts and controls](../../mec1/README.md). No branch built.
