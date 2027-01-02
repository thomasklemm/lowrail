# Limits of our merged Rails fixes, checked again

2026-12-30, Rails main a08502b3e0 (nested and readonly probes: cf3c55ca18) against 8.1.4.1, Ruby 4.1.0. TSD1 listed ranges, `NOT` and `OR` as
ignored, and nobody followed up until a maintainer fixed them. So an Opus subagent read the notes of our Rails items since November for
other wrong behaviour that remains. It searched the items by keyword and did not read each in full.

| From | What is still wrong | 8.1 | Decision |
| --- | --- | --- | --- |
| HMT1 | `many?` or `one?` on an empty `has_many :through` of a new record leaves it empty after the save | right | a maintainer's open 61263 |
| PLK1 | `many?` and `one?` don't count built records | wrong too | with MNY1 |
| SAR1 | an encrypted column's length error appears once per class in the STI chain | wrong too | ECL1, rebuilt 2027-01-02: the old limit also rejects valid values ([results](../ecl1/README.md)). The held second form: [patch](ecl1.patch), [probe](ecl1_probe.rb) |
| PR59617 | `Time` with a zone object raises when a calculation lands in the skipped spring hour | wrong too | TGZ1, queued |
| HMT1 | `has_many :through` over a `has_one :through`: the `has_one`s stay `nil` after the save | right | lead, needs a nested chain, a read before the save and a record created by id |
| OP9, RCM1 | `attr_readonly` on a loaded model: records loaded before accept the value in memory; after an early `define_attribute_method`, all do | right | lead, rare |
| SEL1 | an error outside `StandardError` in a streamed template isn't logged | right | not pursued, the merge narrowed the rescue, probably on purpose |
| GRO1 | `increment!(touch: true)` with a readonly `updated_at` raises after the row was updated | right | not pursued, `touch` refuses that column anyway |

I ran [top_three.rb](top_three.rb) and [readonly.rb](readonly.rb) myself. [nested_through.rb](nested_through.rb) was run by the subagent only.
