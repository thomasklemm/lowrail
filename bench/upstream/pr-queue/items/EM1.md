---
id: EM1
repo: rails/rails
kind: perf
area: Active Model, Error.generate_message
reviewer: "Active Model maintainers"
branch: thomasklemm/error-message-skip-scoped-rewalk
head: "c2b3e2a970"
base: main
built_on: "8b77cc819b"
depends_on: []
stacked_on:
alternative_of:
evidence: [bench/upstream/error_messages, bench/upstream/error_messages/body/em1/cg-4010, bench/upstream/error_messages/body/em1/cg-master, bench/upstream/error_messages/body/em1/wall-zjit, bench/upstream/error_messages/body/em1/slowest-4010]
impact: "Every validation message without a model-scoped translation (the default) stops repeating the model's lookups: errors.full_messages −10.2% Callgrind instructions interpreted and −9.5% under YJIT on 4.0.10, −8.9% Callgrind and −8.5% wall time [−9.0%, −7.8%] under ZJIT on master, 19 fewer objects per message; invalid-form requests in census apps −0.6% to −9.8% instructions (redprints-cfp −9.8% / −9.1% YJIT, blog −6.8%). Reach: every app with validations, on invalid submissions only (census lead B: 6–49% of those requests). Costs: +1.6% / +3.2% instructions (interpreter / YJIT) and 4 objects per message when the model's own translation hits, +20% when no translation exists."
rank: 3
risky: false
state: built
pr:
note: "2026-11-30: built from census 14 lead B (Thomas asked for it now). Ownership: rails/rails#58983 (Kutomore) changes the `:message` branch of the same method's tail (`key = defaults.shift` / deprecation when a model attribute translation overrides `:message`); this change only runs `unless options[:message]` and leaves that tail as is, `git merge-tree` of c2b3e2a970 with the PR head 789c48d689 conflicts only in activemodel/CHANGELOG.md, between their older base and current main (this branch has no CHANGELOG entry), and error.rb merges cleanly, so it neither duplicates nor conflicts. No other open PR or issue on the cost (gh search). Record, probe and measurements: bench/upstream/error_messages/README.md."
ownership: {date: 2026-11-30, checked: ["open PRs naming generate_message that change activemodel/lib/active_model/error.rb"], hits: ["names generate_message, changes its file (1 open PRs name it): rails/rails#58983 (PR, open, Kutomore): Deprecate attribute translations overriding validation :message"]}
passes: []
---

# Skip the model's keys when falling back to generic error messages

While profiling a few Rails apps, error messages stood out on invalid form submissions. When a message has no translation in the model's scope, `ActiveModel::Error.generate_message` looks up the model's keys twice: the first `I18n.translate` tries them and misses, then the fallback call starts from the same key and lists them again ahead of `errors.attributes` and `errors.messages`. Each miss is a nested translate that throws a `MissingTranslation`, and without model-specific error translations that covers every "can't be blank".

This tries the generic keys right after the model's keys miss, still starting from the model's first key, so fallback locales and chained backends try the keys in the same order. The full lookup stays last, so a missing translation still lists every key considered.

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
unterscheiden sich).
