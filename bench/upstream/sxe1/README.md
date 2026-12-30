# What Rails shows, logs and reports for syntax errors and odd messages (SXR1, SXE1, DEP1)

`pages.rb` boots an app and prints, per request, the exception the page names, the first one in the log and what a
`Rails.error` subscriber gets. `pages.sh CHECKOUT...` runs it per checkout. Ruby 4.0.7, 2026-12-30.

Columns in `runs/`: `stable` is 8-1-stable `67d2846e2d`, `main` is `b5516ad574`, `sxr` is SXR1, `sxe` is SXE1, `both` has
SXR1 and SXE1, `dep` is DEP1. SXE1 ran before its commit, with the same code as `c68d6dcd27`.

| Syntax error in a file loaded during a request | 8.1 and main | SXR1 | SXR1 and SXE1 |
|---|---|---|---|
| Development, reloading on | page and log show `ArgumentError` | `SyntaxError` | `SyntaxError` |
| Development, reloading off | `SyntaxError` | `SyntaxError` | `SyntaxError` |
| Production settings | `ArgumentError` leaves the app and is reported | 500 page, `SyntaxError` reported | the same |

| The same next to a Latin-1 comment | 8.1 | main | SXE1 | SXR1 and SXE1 |
|---|---|---|---|---|
| Development, reloading on | leaves the app, not logged | plain 500 page, not logged | `ArgumentError` with the syntax error as cause | `SyntaxError` |
| Development, reloading off | leaves the app, not logged | plain 500 page, not logged | `SyntaxError` | `SyntaxError` |

| Binary message with an accent, ASCII template | 8.1 | main | DEP1 |
|---|---|---|---|
| Template or routing error, no editor | details | plain 500 page | details |
| The same, editor configured | plain 500 page | plain 500 page | details |

Ruby 3.4.13, 4.0.7, 4.0.9 and 4.0.10 quote the source around the error, so the message contains the Latin-1 bytes. Ruby
4.1.0 leaves the quote out with its default parser. Ruby 3.4.13 also cuts characters in half in long lines (`cut_probe.rb`). With `--parser=parse.y`, 4.1.0 gives invalid messages for Latin-1 method names and
symbols (`syntax_probe.rb`).

An ordinary error with an invalid UTF-8 message (`invalid-message-tel1.txt`): TEL1 gets the ones raised in a template
logged and shown again. What remains is the development page with the HTML 4 sanitizer and the JSON answer. Both have the
error in the log, so it isn't worth a change of its own.
