# AJK2: keyword arguments collected with `ruby2_keywords`

Rails main 903bb50d2a, 8-1-stable ee7a604794, fix 2390917425 (fork branch `ajk2-serialize-flagged-keywords`), Ruby 4.1.0,
2026-12-31. Found by view_component 4.25.0 in the [third ecosystem round](../../../docs/upstream/ecosystem-round-3.md).

**Cause:** 9b973bf12d (rails/rails 60468) marks a job's keyword arguments by type, `KeywordArguments`, and no longer looks at
the `ruby2_keywords` flag. 8d9d280172 (61168) flags the arguments Active Job returns, not the ones it receives.

**Fix:** `KeywordArguments.===` also matches a flagged Hash, inside the load-time check that 61168 added, and
`serialize_argument` uses it. From Ruby 4.4 the check fails and `===` is the plain class check, so nothing calls the
deprecated method after load.

[probe.rb](probe.rb) ([runs](runs)): 23 lines over flagged, plain, String-keyed, mixed, nested, indifferent and mid-array hashes,
assigned `arguments`, `perform_now` and `perform_later`. Main differs from 8-1-stable in 12 lines, the fix in none.
9b973bf12d has the difference and its parent doesn't; 8d9d280172 still has it.

**Siblings:** `_perform_job` and `MailDeliveryJob` also test for `KeywordArguments`, but fall back to a splat, which passes a
flagged Hash as keywords. The probe covers the first. Other callers of the pattern, from their code: palkan/ajdc,
seuros/stampeded and Naman9271/Jobguard.
