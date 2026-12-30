---
id: ECL1
repo: rails/rails
kind: fix
area: "Active Record, encryption"
reviewer:
branch: one-length-error-for-encrypted-columns
head: "f33dbc961ab7f0d74ec64c92eb7f8a060feda657"
base: main
built_on: "a08502b3e0"
introduced_by: f0fe547e20
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [bench/upstream/limits_audit]
impact: "A too long value in an encrypted column gives the same length error once per class of the STI chain, and once more after each schema reload. The record is invalid either way. 8.1 does the same."
rank: 5
risky: true
state: held
note: "2026-12-30: held, the fix is too big for a repeated message. Three forms were built. Reusing a validator with the same limit adds 8 lines and still repeats the error when a parent encrypts the attribute later, and keeps an old limit after a reload. Replacing the validator handles both, with its own validator class and changes to the callback chain (ecl1.patch, not pushed), but User.clear_validators! after both classes loaded also removes the check of a subclass. Checking the limit when a record is validated is the simplest and has none of these cases, but validators_on no longer lists the length, which form builders read for maxlength. Take it up again if someone reports it, or if validators get a way to be replaced."
passes: []
---

# Validate the column size of encrypted attributes once

Not to be opened. The patch is `bench/upstream/limits_audit/ecl1.patch`.

## For Thomas

What breaks: a model and its subclass share an encrypted column with a length limit. A value that is too long shows the same error message twice for the subclass.

Why it waits: the value is rejected either way, 8.1 behaves the same, and every fix we found is either incomplete or much bigger than the problem.
