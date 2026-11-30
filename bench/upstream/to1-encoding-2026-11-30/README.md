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

`thomasklemm/tag-attributes-own-string` @ `d25f4c3d16`, on rails/rails main `8b77cc819b` (tag_helper.rb unchanged
since `2e299253f9`), lease-pushed over `18fd3c4a07`. One commit, Thomas as author and committer, no trailers. Same
shape as `18fd3c4a07` (`tag_options` takes an optional String to append to; no new public method on TagBuilder),
plus one line in each of the two writers:

```ruby
output.force_encoding(Encoding::UTF_8) if output.encoding == Encoding::US_ASCII
```

Plain sentences: `tag()` starts the tag's String with `<name`, has `tag_options` append the attributes if there
are options, appends `>` or ` />`, sets the String to UTF-8 if it ended up US-ASCII, and returns it frozen as a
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

Pending: `body/TO1-4010` (objects, Callgrind interp and YJIT, 4.0.10), `body/TO1-master` (objects, Callgrind interp
and ZJIT, master `0d399335b7`), benchmark-ips and wall cohorts on this a1.xxlarge orb, page objects.
