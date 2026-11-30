---
id: HM6
repo: hashie/hashie
fork: thomasklemm/hashie
kind: fix
area: Mash method name suffixes (Mash#_method_name_and_suffix, Mash#_method_suffix)
reviewer: dblock
branch: thomasklemm/mash-suffix-boundary
head: "83aa1ae250fe022160782753197f053b39a7139f"
base: master
built_on: "32fdb4f25f"
introduced_by: 671
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "Mash no longer reads a `_` suffix from the last byte of a Shift_JIS, Big5 or GBK character: since 671 (unreleased, master is 6.1.0) a name ending in such a character answered respond_to? with true and returned the value of the key before it. The check costs 1 to 5% CPU on the four Duel benchmarks that call suffixed or missing methods; the commit before 671 is still slower than the fix."
evidence: [bench/upstream/hashie_perf/suffix-boundary, bench/upstream/hashie_perf/suffix-boundary/duel, bench/upstream/hashie_perf/suffix-boundary/out/sweep, bench/upstream/hashie_perf/review-671]
rank: 1
risky: true
state: held
pr:
note: "2026-11-30, second round: the two cheaper guards the coordinator asked for are exact in the same sweep and both cost more than the head. h (name.encoding == US_ASCII or UTF_8, else end_with?) is red under YJIT in 2 of 2 attempts (respond_to? 1.092 and 1.089, suffix reads 1.072 and 1.058) and under ZJIT in 1 of 2 (1.113). i (end_with?(*ALLOWED_SUFFIXES) decides, the table picks the suffix) is red under all three, 14 benchmarks 6 to 36% slower than master. The fresh A/A probe was green in all nine jobs; over both rounds ZJIT A/A read respond_to? between 1.008 and 1.042. The head stays the cheapest exact check measured. Still held: the fallback is to open the head and state the ZJIT cost in the body, which the coordinator decides with Thomas. Heads held/HM6-h and held/HM6-i are in the bundle. Before that, 2026-11-30 HELD by the coordinator's rule: the variant must be exact and green under all three Perf jobs, and none is. The head (`ascii_only? || end_with?`) is exact (0 differing rows against the commit before 671 outside UTF-16/32 on Ruby 3.0.7, 3.4.7, 4.0.10, master and JRuby 10.1.3.0) and green under the interpreter and YJIT in 3 of 3 Duel attempts, but red under ZJIT in 2 of 3: respond_to? 1.071 [1.062, 1.081] and 1.065 [1.054, 1.077] against hashie's 1.05 limit, then 1.044 unsettled; the same benchmark read 1.042 in one of three ZJIT A/A attempts. The `_`-only variants d, e, f and g are red under YJIT or ZJIT in at least one attempt. Not sent to thermos-sol or Astra; the body below is a draft no reviewer has seen. Unblocks with Thomas's call: open as it is and name the ZJIT cost in the body, try a cheaper guard first (a check on name.encoding, or end_with?(*ALLOWED_SUFFIXES) with the table only picking the suffix; neither is measured), or file an issue instead. CHANGELOG number 674 was the next free one at 07:38 UTC; spare heads 675 5717557285 and 676 ddfe16df1a. All heads are in bench/upstream/hashie_perf/suffix-boundary/candidates.bundle (held/HM6, held/HM6-675, held/HM6-676, held/HM6-d to -g); the fork branch stays until the call."
passes: []
---

# Fix Mash reading a `_` suffix from the last byte of a character

Since #671 Mash finds a method name's suffix from its last byte. In Shift_JIS, Big5 and GBK the second byte of a character can be 0x5F, the byte of `_`, so a name that ends in such a character is read as a key with the `_` suffix:

```ruby
mash = Hashie::Mash.new('得'.encode('Windows-31J') => 'key')
name = '得点'.encode('Windows-31J') # 点 is the bytes 93 5F

mash.respond_to?(name) # => true, false in 6.0.0
mash.public_send(name) # => "key", nil in 6.0.0
```

A name that isn't ASCII is now also checked with `end_with?`, which respects the character boundary. #671 isn't released yet, so this would be good to have before 6.1.0.

Duel on Ruby 4.0 against master: the benchmarks that call suffixed or missing methods take 1 to 5% more CPU, and `respond_to?` under ZJIT up to 7%, which can fail the ZJIT job. They stay faster than before #671.
