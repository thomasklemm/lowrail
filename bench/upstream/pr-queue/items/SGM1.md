---
id: SGM1
repo: rails/rails
kind: fix
area: "Active Record, generated attribute methods"
reviewer: "matthewd (59530), tenderlove (attribute layouts)"
base: main
built_on: "6a14d2b4bb1a9554f0b522cd749b08af6ad7e14b"
introduced_by: 59530
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2d35f-9691-7066-9822-3e337921311c
evidence: [bench/upstream/sgm1, bench/upstream/shr1]
impact: "Unreleased 8.2 regression: when one thread drops a column and resets the model while another generates its attribute methods, the dropped column's reader stays. With forced timing, a reader returns another column's value."
rank: 60
risky: true
state: held
pr:
note: "2027-01-02: held, nothing built. The wrong value needs forced timing; ordinary threads only kept the reader of the dropped column. Expiring the methods under the schema monitor reverses the order of the two locks in define_attribute_methods and can deadlock, so a fix needs a new lock order. Unblocked by a wrong value with ordinary threads or a report from an app. SHR1 and SLD1 don't change it. Found by Opus while reviewing SHR1."
passes: []
---

# Keep generated attribute methods in step with a concurrent reset

No change is built. The evidence README has the cause and the reason.
