

# Fix Mash reading a `_` suffix from the last byte of a character

Since #671 Mash finds a method name's suffix from its last byte. In Shift_JIS, Big5 and GBK the second byte of a character can be 0x5F, the byte of `_`, so a name that ends in such a character is read as a key with the `_` suffix:

```ruby
mash = Hashie::Mash.new('得'.encode('Windows-31J') => 'key')
name = '得点'.encode('Windows-31J') # 点 is the bytes 93 5F

mash.respond_to?(name) # => true, false in 6.0.0
mash.public_send(name) # => "key", nil in 6.0.0
```

A name that isn't ASCII is now also checked with `end_with?`, which respects the character boundary. #671 isn't released, so this would be good to have before 6.1.0.

The check has a small cost. In Duel on Ruby 4.0 against master, `respond_to?` measured 3 to 6% more CPU under the interpreter and YJIT, and the three other suffix-call benchmarks 1 to 4%. These benchmarks were faster than before #671 in the earlier comparison. Under ZJIT `respond_to?` measured 4 to 8% more, versus 1 to 4% on identical code. The ZJIT job failed in two of three attempts.
