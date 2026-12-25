# Ruby 4.1.0 overlays for TD1

`script/census setup --ruby ~/rubies/v4.1.0-149c31e378 --ruby-overlays bench/upstream/td1/overlays-4.1.0`.
Each `APP.patch` is frontier-master's gem overlay; each `APP.sh` runs after it in the copy:
Lobsters gets CE2's typed-store initializer (Rails main's `prefers_color_scheme` error), Mastodon drops the
test-only flatware-rspec (it declares `ruby < 4.1`), Discourse vendors tokenizers as on master.
