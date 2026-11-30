---
id: EM1
repo: rails/rails
kind: perf
area: Active Model, Error.generate_message
reviewer: "Active Model maintainers"
branch: thomasklemm/error-message-skip-scoped-rewalk
head: "c36278bed7"
base: main
built_on: "8b77cc819b"
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/error_messages, bench/upstream/error_messages/body/em1/cg-4010, bench/upstream/error_messages/body/em1/cg-master, bench/upstream/error_messages/body/em1/wall-zjit, bench/upstream/error_messages/body/em1/slowest-4010]
impact: "Every validation message without a model-scoped translation (the default) stops repeating the model's lookups: errors.full_messages −10.2% Callgrind instructions interpreted and −9.5% under YJIT on 4.0.10, −8.9% Callgrind and −8.5% wall time [−9.0%, −7.8%] under ZJIT on master, 19 fewer objects per message; invalid-form requests in census apps −0.6% to −9.8% instructions (redprints-cfp −9.8% / −9.1% YJIT, blog −6.8%). Reach: every app with validations, on invalid submissions only (census lead B: 6–49% of those requests). Costs: +1.6% / +3.2% instructions (interpreter / YJIT) and 4 objects per message when the model's own translation hits, +20% when no translation exists."
rank: 3
risky: false
state: in-review
pr:
note: "2026-11-30: thermos-sol approves c36278bed7 (round 2); Astra started once on this head and body (DECISIONS, Fewer Astra rounds). Opus approves c36278bed7 (delta); its body nit adopted (body-only, head unchanged), sent to thermos-sol with the round-2 delta. 2026-11-30 (round 2): head c36278bed7, same tree as c2b3e2a970, commit message only. thermos-sol R1 (a pure Proc at the model's first key that builds its result from :default answers differently or raises) reproduced in bench/upstream/error_messages/proc_default_probe.txt; inherent to any shape that skips the re-walk, so the builder accepts it as a boundary outside the contract (README, Accepted boundary) instead of reverting, names it in the commit message (thermos-sol's replacement merged with opus's generic-key call counts) and in one body sentence, and asks thermos-sol for a verdict on that boundary; if thermos-sol still holds, the item goes to held. Opus's README paragraph adopted verbatim; body trimmed to 144 words (opus nit 3, thermos nit on precedence); loop kept (reviewers split on two-catch, nit). Delta sent to both. Round 1: in review on c2b3e2a970: thermos-sol (T-01a22e5a-945b-73e1-adfd-ec572eaed5ac, gpt-6.1-sol xhigh) and opus (T-01a22e5b-206a-76a1-9d91-825374f4ad61, opus 5.5 high) with one brief naming the extra-lookup and hit-path risks and the loop vs two-catch shape question; Astra once after thermos-sol approves (DECISIONS, Fewer Astra rounds). Built from census 14 lead B (Thomas asked for it now). Ownership: rails/rails#58983 (Kutomore) changes the `:message` branch of the same method's tail (`key = defaults.shift` / deprecation when a model attribute translation overrides `:message`); this change only runs `unless options[:message]` and leaves that tail as is, `git merge-tree` of c2b3e2a970 with the PR head 789c48d689 conflicts only in activemodel/CHANGELOG.md, between their older base and current main (this branch has no CHANGELOG entry), and error.rb merges cleanly, so it neither duplicates nor conflicts. No other open PR or issue on the cost (gh search). Record, probe and measurements: bench/upstream/error_messages/README.md."
ownership: {date: 2026-11-30, checked: ["open PRs naming generate_message that change activemodel/lib/active_model/error.rb"], hits: ["names generate_message, changes its file (1 open PRs name it): rails/rails#58983 (PR, open, Kutomore): Deprecate attribute translations overriding validation :message"]}
passes:
  - {reviewer: thermos-sol, orb: "T-01a22e5a-945b-73e1-adfd-ec572eaed5ac", head: "c2b3e2a970", date: 2026-11-30, verdict: changes, open: "R1: a pure, idempotent Proc at the first model key whose result depends on :default returns different text, or raises where main returns, through errors.add(...).message (Simple, Fallbacks, Chain; i18n 1.14.8 and 1.15.2; em1_proc.rb). Replacement offered: revert to main (hold). Commit sentence 'Proc translations resolve them as before' false; exact replacement given for a widened candidate. 486,513 further ordinary cases (option matrix through errors.add, AR STI on sqlite, i18n-active_record cached/uncached/Missing, rails-i18n ru, Gettext PO, Rails' raising handler, Metadata) zero differences. Body numbers reproduced from raw data (Callgrind totals, 651 -> 594, ZJIT wall -8.45% [-8.97%, -7.80%]). Nits: prefer two consecutive catches (70/74/70 objects on a model hit), the +20% missing path can run in production through a handler, 'same order' -> preserved precedence, 'Each missing default requires a nested translate'. Test useful; no comment lines. Report: https://ampcode.com/artifacts/em1-detailed-review-67cb7aae-431f-4946-923b-2c290055c181"}
  - {reviewer: opus, orb: "T-01a22e5b-206a-76a1-9d91-825374f4ad61", head: "c2b3e2a970", date: 2026-11-30, verdict: changes, open: "Code, test, commit message and body approved; one must-fix in the record: the Accepted difference paragraph also needs generic-key Proc call counts (+1 in 92, +2 in 4 of the 266) and on_fallback / Metadata seeing default: [generic keys]; exact paragraph given and adopted verbatim. 42/42 errors.add option cases, 768 plural-gap cases, Rails raise_on_missing handler, AR locale taken/required on the saving path: same as main. Slip mutant fails the new test; focused AM suites 732/733/733 runs green on base/head/two-catch. Nits: keep the loop (two-catch fine too; scratch Callgrind model hit 281,185 / 287,089 / 281,039), costs acceptable, body at the 150-word ceiling."}
  - {reviewer: opus, orb: "T-01a22e5b-206a-76a1-9d91-825374f4ad61", head: "c36278bed7", date: 2026-11-30, verdict: approve, open: "Delta confirm. Tree 57136b3491 equal to c2b3e2a970, parent 8b77cc819b. R1 reproduced (proc_default_probe, Ruby 4.0.9, i18n 1.14.8); boundary acceptable: only Procs reading :default, list internal to a :nodoc: method, no re-walk-skipping shape avoids it; 2176f4b30c checked via gh api and compare (landed in 6.0.0 after beta2). Commit message and body accurate. Nits: body sentence 'shorter :default list' -> 'receives just the generic keys as :default' (adopted, body-only); body 154 words by its count; commit 'these keys' could say 'the model's and the generic keys'."}
  - {reviewer: thermos-sol, orb: "T-01a22e5a-945b-73e1-adfd-ec572eaed5ac", head: "c36278bed7", date: 2026-11-30, verdict: approve, open: "Round 2 delta, body at Lowrail e94c25d2. R1 still reproduces; the explicitly disclosed result/exception boundary accepted because Rails documents precedence and interpolation, not a stable generated :default array (:nodoc: and the history alone would not justify it). Commit message names result or exception changes; final body sentence approved verbatim, 152 words with caption. Identical trees, empty c2b3e2a970..c36278bed7 diff; proc probe on Ruby 4.0.10 x i18n 1.14.8/1.15.2 x Simple/Fallbacks/Chain; test file 33 runs, 42 assertions, 0 failures; diff --check clean. Nit kept: two catches would avoid the eager model-hit objects; loop accepted, L1. Report revision 2: https://ampcode.com/artifacts/em1-detailed-review-67cb7aae-431f-4946-923b-2c290055c181; receipts .amp/in/orb-backup/em1-thermos-sol-round2-evidence.tar.xz (sha256 97269c86...)"}
---

# Skip the model's keys when falling back to generic error messages

While profiling a few Rails apps, error messages stood out on invalid form submissions. When a message has no translation in the model's scope, `ActiveModel::Error.generate_message` looks up the model's keys twice: the first `I18n.translate` tries them and misses, then the fallback call lists them again ahead of `errors.attributes` and `errors.messages`. Each missing default throws a `MissingTranslation`, and without model-specific error translations that covers every "can't be blank".

This tries the generic keys right after the model's keys miss, still starting from the model's first key, so fallback locales and chained backends keep the same precedence. A Proc translation stored at the model's first key now also receives just the generic keys as `:default`, so one that reads `:default` can answer differently.

`errors.full_messages` with three errors, Callgrind instructions per call, Ruby 4.0.10:

| | main | branch | |
| --- | ---: | ---: | ---: |
| Interpreter | 2,639,284 | 2,369,786 | −10.2% |
| YJIT | 1,459,619 | 1,320,292 | −9.5% |

The call also allocates 57 fewer objects (651 to 594), and under ZJIT on Ruby master it takes 8.5% less time.

## For Thomas

Wenn ein Modell für eine Fehlermeldung keine eigene Übersetzung hat (der Normalfall), sucht `generate_message` erst
die Modell-Schlüssel ab (alle verfehlt) und ruft dann noch einmal `I18n.translate` mit denselben Modell-Schlüsseln
plus den generischen `errors.attributes.*`/`errors.messages.*` auf, sodass jeder Fehlversuch doppelt passiert. Die
Änderung probiert direkt danach denselben ersten Schlüssel nur mit den generischen Schlüsseln als Defaults; der
vollständige Aufruf bleibt als letzter Schritt, daher bleiben Ergebnis, Fallback-Locales, Chain-Backends und die
"Translation missing"-Meldung gleich (Differentialprobe über 80.000 Fälle, nur Aufrufzahlen von Proc-Übersetzungen
unterscheiden sich, und das `:default`, das ein Proc am ersten Modell-Schlüssel sieht). Ein Proc dort, das sein
Ergebnis aus `:default` baut, kann anders antworten; das steht im Body.
