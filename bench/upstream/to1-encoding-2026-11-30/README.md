# TO1 rebuilt with main's result encoding (2026-11-30)

Thomas parked TO1 on 2026-11-28 because head `18fd3c4a07` returned an invalid US-ASCII String where main returns
valid UTF-8, for an attribute value marked US-ASCII that holds non-ASCII bytes (realistic in containers without a
locale). He asked for a shape that keeps main's result encoding in every case and still saves the object. This
record has the new head, why it is exact, the ownership check against rails/rails#57999 and the measurements.

## Why main returns UTF-8

Main builds the void tag by interpolation, `"<#{name}#{tag_options(...)}#{tag_suffix}"`, which compiles to
`rb_str_concat_literals` (string.c, `0d399335b7` lines 4002–4026). It appends each part with `rb_str_buf_append` and
then, when a part's encoding is not US-ASCII while the result so far is US-ASCII, gives the result that part's
encoding. `tag_options` appends the attributes to `+""` with `<<`, and a 7-bit String takes the encoding of a
non-7-bit String appended to it, so for `"é".b.force_encoding("US-ASCII")` the attribute String is US-ASCII (invalid).
Interpolating it is US-ASCII too, until the UTF-8 literal suffix (`" />"` or `">"`) is appended, which turns the
result to UTF-8. `18fd3c4a07` appended the suffix with `<<`, which keeps US-ASCII.

The same rules give the only difference between appending everything to one String and main's two Strings: with
`<<`, the result takes the encoding of the first non-7-bit part (name or attribute piece), else stays UTF-8 from
the `"<"` literal; two non-7-bit parts with different encodings raise `Encoding::CompatibilityError` either way.
Main ends the same, except that a US-ASCII result becomes UTF-8 at the suffix. A US-ASCII result can only come
from a non-7-bit, so invalid, US-ASCII part. (`enc_theory.rb` checked the two literal forms
on 4.0.10 and master.)

## The new head

`thomasklemm/tag-attributes-own-string` @ `3ac4453c8c` (built as `d25f4c3d16`; same tree), on rails/rails main `8b77cc819b` (tag_helper.rb unchanged
since `2e299253f9`), lease-pushed over `18fd3c4a07`. One commit, Thomas as author and committer, no trailers. Same
shape as `18fd3c4a07` (`tag_options` takes an optional String to append to; no new public method on TagBuilder),
plus one line in each of the two writers:

```ruby
output.force_encoding(Encoding::UTF_8) if output.encoding == Encoding::US_ASCII
```

Plain sentences: `tag()` starts the tag's String with `<name`, has `tag_options` append the attributes if there
are options, appends `>` or ` />`, sets the String to UTF-8 if it ended up US-ASCII, and freezes that String before wrapping it in an unfrozen
SafeBuffer. `self_closing_tag_string` does the same with its suffix. `tag_options` appends to the String it is given,
or to a new one, and returns it unless it stayed empty.

The test `test_tag_with_non_ascii_bytes_in_a_us_ascii_value` checks `tag(:input, ...)`, `tag.input` (void, `>`) and
`tag.path` (self-closing, ` />`) against the UTF-8 HTML. It passes on main and on the head, and fails on the head
without the two lines (`~/w/rails-nofix`: 1 run, 1 failure).

## Exactness (receipts)

All on Ruby 4.0.10, main `8b77cc819b` against head `d25f4c3d16` (`results/equivalence_sha256.txt`):

* `enc_probe.rb` (new, 3,256 cases): `tag()` with Symbol and String names and `open`, `tag.input`, `tag.path`,
  `tag.div`, `content_tag`, `tag.attributes`, and `text_field_tag`, `hidden_field_tag`, `submit_tag`,
  `check_box_tag`, `image_tag`, `tag.img`, `tag.meta`; values, keys, data/aria keys and values, class Arrays,
  `hidden:` and `escape: false` in UTF-8, US-ASCII, ASCII-8BIT, ISO-8859-1, Windows-1252, Shift_JIS, EUC-JP and
  UTF-16LE, each 7-bit, valid non-ASCII and invalid where the encoding allows, plus empty Strings and a Symbol;
  every pair of those values as two attributes; names in seven encodings and forms with every value. Each line prints class,
  encoding, `valid_encoding?`, `frozen?`, `html_safe?` and bytes, or the exception class and message. Main and head
  byte-identical; head without the fix differs in 276 lines, every one a US-ASCII result where main is UTF-8
  (`results/enc_main_vs_nofix.diff`).
* `to1-open-2026-11-27/to1_probe.rb` (13,487 cases, see that README for its coverage): identical, same hash as on
  2026-11-27.
* `form_helper_stack/sweep_fuzz.rb` (86,726 lines): identical, same hash as on 2026-11-27.
* `astra_check.rb` (`results/astra_check_*.txt`): only the two differences Thomas accepted on 2026-11-27 remain (an
  attribute `to_s` mutating the name String; the earlier `Encoding::CompatibilityError` before a later attribute's
  `to_s` raises). Frozen view `tag(:br)` and both custom elements as on main.
* `astra2_check.rb`: the parked case now gives UTF-8, valid, transcodes, as on main.
* `turbo_boost_prepend.rb`: identical (a `tag_options(options, ...)` prepend sees `tag()` and void tags).
* Action View `rake test`: main 2,986 + 252 + 179 runs, head 2,987 + 252 + 179 (the new test), 0 failures
  (`results/av_*.txt`).
* Checklist: (1) singleton/prepend on user values: values go through the same `append_tag_option` in the same
  order (probe logs); (2) Hash and String subclasses: probed; (3) implicit conversions: `to_s`/`to_json` call logs
  identical; (4) calls added on user objects: none; `encoding` and `force_encoding` run on the String the method
  made; skipped: none; (5) no user result adopted as accumulator; (6) mutation during iteration: same `each_pair`
  loops; (7) frozen options, frozen and SafeBuffer values: probed, exceptions identical; (8) load order: same file,
  no new constant or require (`Encoding::UTF_8` is core).
* Boundaries, unchanged from `18fd3c4a07` and accepted then: overrides of the `:nodoc:` `tag_options` that replace
  or freeze its return value, or take exactly `(options, escape = true)`, no longer shape `tag()` and void tags.

## Reviews of the code (2026-11-30)

* thermos-sol (`openai/gpt-6.1-sol` xhigh, thread T-01a22dfb-bab1-748b-8a64-371c63d0d3f4) on `d25f4c3d16`: approve,
  both lanes, no must-fix; L1, the line needs no comment, the test catches either writer missing it. Its own
  checks: 103-encoding helper differential (120,400 rows), callback/subclass/SafeBuffer/shared/frozen/fiber
  differential (2,688), 12,000 mixed-name pairs and 13,596 String-association cases on 4.0.10 and 3.3.5, all
  identical apart from the accepted earlier CompatibilityError. Nits: ENV under the C locale is BINARY, not US-ASCII
  (commit message), and the SafeBuffer is not frozen (this README); both adopted verbatim.
* opus (`anthropic/claude-opus-5-5` high, thread T-01a22dfb-c492-7407-a5d1-6cbb498eab19) on `d25f4c3d16`: changes,
  only the same "or ENV" sentence (replacement identical to thermos-sol's, adopted verbatim). Code exact: no input
  where a successful result differs in encoding, bytes, class, `frozen?` or `html_safe?` (`to1_opus_probe.rb` 3,554
  cases, `to1_name_pairs.rb` 1,134, `to1_names2.rb` 40; also under `LANG=C`, `-E ISO-8859-1:UTF-8` and YJIT with
  threshold 1). It read `rb_str_concat_literals`, `rb_str_buf_append` and `rb_enc_cr_str_buf_cat` on 4.0.10 and
  master and the ZJIT/YJIT paths that call them, and confirmed the argument above. Two instances of the accepted
  earlier-CompatibilityError class, recorded here: (a) a name and two attribute values all non-7-bit in different
  encodings raise on both sides, with the two encodings named in the other order (230 of 1,134 pair cases, e.g.
  `tag("café-x", id: "caf\xE9".b, title: "café")`); (b) a name object whose `to_str` is `"input"` and whose `to_s`
  returns UTF-16LE or ISO-2022-JP raises at `+"<#{name}"`, before an attribute's own error or `to_s` (16 of 3,554).
  Real String and Symbol names in those encodings fail the name check on both sides.

The commit message fix makes the head `3ac4453c8c` (same tree `2be5a69f22` as `d25f4c3d16`), lease-pushed over
`d25f4c3d16`. The measurements below ran on that tree.

## rails/rails#57999

Its diff (head `1f1c28b97a`, one commit, last activity 2026-07-05, 2 reviews, no comments) makes `tag_option`,
`boolean_tag_option` and `prefix_tag_option` append to the attribute String instead of returning one String per
attribute. Main did that since in amatsuda's merged rails/rails#59117 (`49580d1d04`, "Append tag attributes without a
string per attribute"), with `append_*` methods, so #57999 now conflicts with main itself: 6 hunks in
tag_helper.rb. Merged onto the TO1 head it gives the same 6 hunks, byte for byte (`git merge-tree`). TO1 removes a
different object (the attribute String as a whole, not one per attribute), so the two neither conflict nor
duplicate. "TO1 with #57999 applied" has no separate tree to measure: resolving #57999 onto main leaves main's
`append_*` code, so main is that base.

## Measurements

Base rails/rails main `8b77cc819b`, head tree `2be5a69f22` (`d25f4c3d16`, then `3ac4453c8c`). Ruby 4.0.10 (mise)
for the interpreter and YJIT; Ruby master `0d399335b7` (`--enable-zjit --enable-yjit optflags=-O3`,
`zjit_gap_bet/setup.sh ruby`) for ZJIT. This orb: a1.xxlarge, 16 vCPUs, Intel Xeon Processor @ 2.60GHz (`lscpu`).
Script [`to1_body.rb`](to1_body.rb), the same as on 2026-11-27.

### Objects and Callgrind per call (`script/upstream-bench`)

[`body/TO1-4010`](body/TO1-4010) (interp, YJIT) and [`body/TO1-master`](body/TO1-master) (interp, ZJIT on master);
both Callgrind runs went in parallel with each other and with the page objects run, which doesn't change
instruction counts. Every JIT window was flat. Change with the A/A in brackets; the 18fd3c4a07 column is the parked
head's change from `to1-open-2026-11-27/body/TO1` (main `2e299253f9`, same tag_helper.rb), to show what the encoding
line costs.

| per call | objects | interp 4.0.10 | (18fd3c4a07) | YJIT 4.0.10 | (18fd3c4a07) | interp master | ZJIT master |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `text_field_tag` | 7 → 6 | −0.1% (0.03%) | −0.7% | −1.3% (0.18%) | −1.7% | within noise (0.21%) | −0.8% (0.10%) |
| `hidden_field_tag` | 9 → 8 | within noise (0.16%) | −0.6% | −1.0% (0.22%) | −1.1% | −0.2% (0.11%) | −0.6% (0.05%) |
| `submit_tag` | 13 → 12 | −0.2% (0.03%) | −0.6% | −1.8% (0.22%) | −1.8% | +0.0% (0.02%) | −0.6% (0.18%) |
| `tag.input` | 4 → 3 | −0.2% (0.04%) | −1.5% | −3.1% (0.09%) | −4.1% | −0.2% (0.00%) | −1.0% (0.11%) |
| `image_tag` | 8 → 7 | within noise (0.18%) | −0.7% | −1.0% (0.06%) | −1.4% | within noise (0.13%) | −0.6% (0.09%) |
| `f.text_field` | 17 → 16 | +0.8% (0.04%) | +0.6% | +0.4% (0.15%) | within noise | +0.7% (0.11%) | within noise (0.84%) |
| `f.check_box` | 20 → 18 | +0.2% (0.03%) | −0.6% | −1.3% (0.04%) | −1.1% | −0.2% (0.15%) | −0.6% (0.23%) |

Objects are the same in every mode (YJIT and ZJIT count one more per form builder call on both sides).

The encoding line costs about 350 interpreter instructions per tag (`tag.input` 26,416 on the parked head, 26,772
here, against 26,821 on main), two method calls (`String#encoding` and `==`) on every tag. That takes most of the
interpreter saving: short `*_tag` calls are now −0.1% to −0.2%, `f.check_box` (two tags) +0.2%, and `f.text_field`
+0.8% (its realloc cost, `to1-open-2026-11-27#the-ftext_field-instructions-2026-11-27`, plus the line). Under YJIT
and ZJIT the line is cheap and the saving stays: −1.0% to −3.1% and −0.6% to −1.0%.

### Pages: objects per request (`script/census`, corpus `censusto1`)

[`page/objects.sh`](page/objects.sh), `page/objects-raw.tar.gz`, [`objects-table.txt`](page/objects-table.txt):
median GC-enabled objects per request, main / main again → head; apps set up with
`script/census setup --corpus censusto1 --rails rails/rails@8b77cc819b… --ruby 4.0.10 --ruby-overlays
fixtures/corpus/frontier-master --apps blog,writebook,casa` (local Redis and PostgreSQL 17 as orb services), head as
`thomasklemm/rails@d25f4c3d16`.

| page | mode | main (A/A) | head | Δ per request |
| --- | --- | ---: | ---: | ---: |
| blog `GET article` | interp 4.0.10 | 1,941.4 / 1,939.3 | 1,917.2 | −23.1 |
| | YJIT 4.0.10 | 1,948.2 / 1,951.3 | 1,928.3 | −21.4 |
| | ZJIT master | 1,920.8 / 1,920.6 | 1,903.0 | −17.7 |
| writebook `GET books` | interp 4.0.10 | 4,357.0 / 4,358.7 | 4,290.1 | −67.7 |
| | YJIT 4.0.10 | 4,372.7 / 4,373.2 | 4,305.5 | −67.4 |
| | ZJIT master | 4,367.3 / 4,367.8 | 4,295.3 | −72.3 |
| casa `GET casa case edit` | interp 4.0.10 | 22,491.6 / 22,490.4 | 22,438.5 | −52.5 |
| | YJIT 4.0.10 | 22,702.3 / 22,705.9 | 22,653.1 | −51.0 |
| | ZJIT master | 22,317.0 / 22,312.6 | 22,261.3 | −53.5 |

The same as on 2026-11-27 within a few objects (21/69/53 then). Page wall time was within noise then and is not
rerun: the per-request saving is below what a page cohort resolves.

### Time per call (`--wall 30`, and benchmark-ips)

Run serially on the quiet orb after the Callgrind and page runs: [`body/TO1-ips-yjit`](body/TO1-ips-yjit) (`--ips 3`,
YJIT 4.0.10), [`body/TO1-wall-yjit`](body/TO1-wall-yjit) (`--wall 30 --wall-mode yjit`, 4.0.10) and
[`body/TO1-wall-zjit`](body/TO1-wall-zjit) (`--wall 30 --wall-mode zjit`, master). Every window JIT-flat (90
processes per case). Change [95%] with the A/A [95%]; the parked head's change on 2026-11-27 (another a1.xxlarge host,
main `2e299253f9`) for comparison.

| per call | YJIT 4.0.10 | A/A | (18fd3c4a07) | ZJIT master | A/A | (18fd3c4a07) |
| --- | --- | --- | ---: | --- | --- | ---: |
| `text_field_tag` | −2.1% [−2.5, −1.4] | +1.6% [+0.3, +2.5], no claim | −2.5% | −0.9% [−1.6, −0.6] | −0.1% [−0.9, +0.5] | −2.4% |
| `hidden_field_tag` | −1.4% [−1.8, −0.7] | +0.8% [+0.2, +2.3], no claim | −2.2% | −0.5% [−1.3, +0.2], no claim | −0.1% [−0.4, +0.6] | −0.6% |
| `submit_tag` | −1.1% [−2.8, +0.1], no claim | +0.6% [−0.6, +1.4] | −2.2% | **+0.9% [+0.5, +1.6]** | +0.1% [−0.7, +0.7] | −1.5% |
| `tag.input` | −3.2% [−4.1, −2.0] | +1.1% [+0.3, +2.2], no claim | −5.7% | −1.0% [−1.7, −0.5] | −0.3% [−0.9, +0.9] | −4.1% |
| `image_tag` | −0.8% [−1.7, −0.2] | +0.2% [−0.4, +1.6] | −1.5% | −0.1% [−0.9, +0.3], no claim | −0.0% [−0.8, +0.6] | −2.1% |
| `f.text_field` | **+1.4% [+0.0, +1.9]** | +0.1% [−0.8, +1.0] | −0.2%, no claim | **+0.9% [+0.3, +1.3]** | +0.1% [−0.9, +1.1] | +0.4%, no claim |
| `f.check_box` | −0.7% [−1.0, +0.3], no claim | +0.5% [−0.1, +0.8] | −1.7% | −0.6% [−0.9, −0.1] | +0.4% [−0.7, +0.8] | −1.5% |

Absolute times on this host are about 30% higher than on 2026-11-27's (ZJIT `tag.input` main 1.83 µs against 1.39 µs).
The YJIT cohort's A/A excluded 0 for three cases, so those three make no claim; the ZJIT cohort's A/A contained 0
everywhere. benchmark-ips (YJIT, best of 3) is mixed and mostly inside or near its A/A: `submit_tag` +6.1% (A/A
0.27%), `hidden_field_tag` +2.2% (0.40%), `text_field_tag` −2.2% (1.04%), `f.text_field` −1.4% (0.77%),
`image_tag` −0.6% (0.26%), `tag.input` and `f.check_box` inside the A/A.

Bold cells are losses the cohort claims (A/A interval contains 0, change interval excludes 0): `f.text_field` under
both JITs and `submit_tag` under ZJIT. DECISIONS ("Evidence and measurement") blocks those until explained or
accepted.

### What the encoding line costs (head against the head without it)

[`body/GUARD-4010`](body/GUARD-4010) and [`body/GUARD-master`](body/GUARD-master): base `~/w/rails-nofix` (the head
without the two lines, uncommitted), candidate the head, same script. Objects are equal (the line allocates
nothing). Instructions per call that the line adds:

| per call | interp 4.0.10 | YJIT 4.0.10 | ZJIT master |
| --- | ---: | ---: | ---: |
| `tag.input` | +438 (+1.7%) | +79 (+0.5%) | +176 (+1.3%) |
| `text_field_tag` | +371 (+0.6%) | within noise | +176 (+0.6%) |
| `submit_tag` | +354 (+0.5%) | +124 (+0.3%) | +161 (+0.4%) |
| `f.text_field` | +717 (+0.6%) | +282 (+0.5%) | +543 (+1.0%) |

The line is one `String#encoding` call and an `==` per tag. ZJIT compiles `String#encoding` as `CCallWithFrame`
(not annotated leaf, so it pushes a frame) and inlines `==` (`--zjit-dump-hir` on a two-line method). Without a JIT
the line costs as much as the saved String: `tag.input` main 26,821, without the line 26,382, head 26,820.

### `f.text_field` by output length (Callgrind)

[`body/FTF-4010`](body/FTF-4010), [`body/FTF-master`](body/FTF-master), script [`to1_ftf.rb`](to1_ftf.rb):

| `f.text_field` | interp 4.0.10 | YJIT 4.0.10 | ZJIT master |
| --- | ---: | ---: | ---: |
| no value | within noise | −1.3% | −0.6% |
| 5 characters | +0.5% | within noise | within noise |
| 11 characters | +0.3% | −1.8% | within noise |
| 31 characters | +0.3% | −1.0% | within noise |
| 5 characters, 3 options | within noise | within noise | −0.5% |

The 5-character value is the body script's input and the worst case seen on 2026-11-27 (buffer growth). Without a
JIT the line now makes every length cost 0.3–0.5% more; under the JITs no length shows a loss in instructions, while
both wall cohorts claim one at 5 characters.

## Decision: held, not opened (2026-11-30)

An exact shape exists: head `3ac4453c8c` keeps main's result for every input probed (encoding, bytes, class,
frozen and html_safe state, exceptions apart from the accepted earlier `CompatibilityError`), both reviewers found it
exact, and it saves one String per tag with attributes (18–72 objects per request on the three pages). But the
check that keeps the encoding costs a method call on every tag, about as much time as the saved allocation:

* without a JIT, instructions are flat or higher (−0.2% to +0.8%; the guard alone +350 to +720 per tag);
* under ZJIT, first by DECISIONS ("judged on ZJIT first"), time per call moves −1.0% to +0.9%, with claimed losses
  on `submit_tag` (+0.9% [+0.5, +1.6]) and `f.text_field` (+0.9% [+0.3, +1.3]), against −0.6% to −4.1% for the
  parked head;
* under YJIT, `f.text_field` claims +1.4% [+0.0, +1.9]; the short-tag wins (−2% to −3%) fall in a cohort whose A/A
  failed for those cases.

Claimed JIT losses block until explained or accepted (DECISIONS, Evidence and measurement). The `f.text_field` and
`submit_tag` losses come from the guard plus, for the 5-character field, the buffer growth seen before; the
`submit_tag` instruction counts still show a ZJIT win, so its wall loss is only partly explained. What remains is an
allocation-only change, with time per call within about ±1% and an encoding line a maintainer has to keep, and
that is not enough for a rails/rails perf PR. Not opened; no Astra pass (Astra runs only before opening). The fork
branch stays at `3ac4453c8c`, and nothing was posted upstream.

What would change this: ZJIT (and YJIT) compiling `String#encoding` as a leaf call would roughly halve the guard's
JIT cost. That is a separate ZJIT question (a `leaf, no_gc` annotation; whether `rb_obj_encoding` qualifies) and not
taken further here. In Rails, any exact shape needs the result's encoding checked per tag, because only
interpolation applies the US-ASCII rule of `rb_str_concat_literals`.
