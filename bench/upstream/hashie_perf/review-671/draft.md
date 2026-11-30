# Draft review for hashie pull request 671 (superseded, never posted)

**Superseded 2026-11-30:** the pull request merged before this went out. The finding is now a fix pull request,
queue item HM6 ([../suffix-boundary/](../suffix-boundary/)). Do not post this text.

For Thomas to approve word for word. It would go as one review of type "Comment" on head
`c6b53fa7f15ad38beb053f3b8d6b00dc1fed5cb9`. Every number is from [README.md](README.md).

The coordinator's calls (2026-11-29): suggest the measured fix, `ascii_only?` or `end_with?(suffix)`; no paragraph on
UTF-16 and UTF-32, which nobody asked about and which is not a finding; type "Comment", since dblock invited the
review. Without that paragraph the first sentence says "every ASCII-compatible encoding", because UTF-16 and UTF-32
names also behave differently (README, Differential probe). The text is everything below the rule; its SHA-256 is
that of `sed -n '/^---$/,$p' draft.md | sed 1d`.

After Astra's note on the first approved version (`2697e71c…`): the text no longer counts the characters. 60, 94 and
126 are the two-byte sequences Ruby accepts as one character; 37 to 126 of them have a Unicode mapping, depending
on the encoding, so a count would need a qualifier the reader does not need.

---

Compared with #670 on names in every ASCII-compatible encoding Ruby has (CRuby 3.0 to master and JRuby 10.1), one thing changes. In Shift_JIS/Windows-31J, Big5 and GBK/GB18030 the second byte of a character can be `0x5F`, the byte of `_`, so a name that ends in such a character now gets the `_` suffix:

```ruby
name = '得点'.encode('Windows-31J') # 点 is the bytes 93 5F
mash = Hashie::Mash.new('得'.encode('Windows-31J') => 1)
name.end_with?('_')    # => false
mash.respond_to?(name) # => false on master, true here
mash.public_send(name) # => nil on master, 1 here
```

With StrictKeyAccess the call returns where master raises `KeyError`. Dozens of characters end in that byte in each: 点, 雲, 神 and ダ in Windows-31J, 北, 起 and 于 in Big5, 開, 確 and 達 in GBK. `?`, `!` and `=` are not affected, and UTF-8 names behave as on master.

`end_with?` checks the character boundary, and a name that is all ASCII doesn't need it:

```ruby
suffix = SUFFIXES_BY_BYTE[name.getbyte(-1)]
if suffix && (name.ascii_only? || name.end_with?(suffix))
```

With that in both helpers the results match #670 in every ASCII-compatible encoding, and the gain stays, under YJIT and ZJIT too. Duel on a fork with #670 as the base (Ruby 4.0.10 on GitHub's runners, CPU time relative to #670, medians of three runs) has reading keys with suffixes at 0.84 for this PR and 0.87 with the check on the interpreter, 0.80 and 0.81 with YJIT, 0.86 and 0.89 with ZJIT. `end_with?(suffix)` without `ascii_only?` gives back about half (0.92, 0.88, 0.93).

The comment above `SUFFIXES_BY_BYTE` and the description say that no byte of a longer character is ASCII, which holds for UTF-8 but not for these encodings. `expect(described_class.new.respond_to?('得点'.encode('Windows-31J'))).to be(false)` would pin it, on JRuby too.
