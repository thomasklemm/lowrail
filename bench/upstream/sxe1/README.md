# SXE1, a syntax error next to a comment that isn't UTF-8

`app.rb` boots a development app that autoloads a model with a syntax error, once with a UTF-8 comment and once with a
Latin-1 comment next to it. Rails 8-1-stable `67d2846e2d` (`stable`), main `d0b049e313` (`base`) and the fix
`b7db70016e` (`rails`), Ruby 4.0.10.

| Comment | 8.1 | main | fix |
|---|---|---|---|
| UTF-8 | error details, logged | error details, logged | error details, logged |
| Latin-1 | the second error leaves the app, not logged | plain 500 page, not logged | error details, logged |

Ruby 4.0.7, 4.0.9 and 4.0.10 quote the source around the error in the message, so it contains the Latin-1 bytes. Ruby
4.1.0 doesn't quote it with its default parser. With `--parser=parse.y`, 4.1.0 gives invalid messages for Latin-1 method
names and symbols (`syntax_probe.rb`).
