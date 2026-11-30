# Rubydex review round 8 (2026-11-30)

RDX9 21062e5971 (duplicate references after a namespace is reopened). Verdicts are in RDX9's `passes:`.

* `astra/rdx9-astra-evidence.tar.gz` (SHA256 2f424211…9f68): checks, base/head release probes, and the differential
  harness. `rdx9-mismatches.json` lists every head mismatch with its full input sequence and the base, head and fresh
  reference lists. Operation tuples are `[URI, source-or-null-for-delete, resolve-after-operation]`. Base 3,385
  mismatching checkpoints of 6,393, head 169, none only on head.
