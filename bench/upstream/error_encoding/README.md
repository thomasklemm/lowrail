# TEL1, DEM1 and DEP1, errors that are not logged or shown

`app.rb` boots a Rails app on Puma. Its pages fail with messages that contain data from a file or another service.
`run.sh CHECKOUT OUTPUT` runs it in production and development with Rails' default log file, and in production with
the generated STDOUT logger. Rails 8-1-stable `67d2846e2d` (`stable.txt`), main `d0b049e313` (`base.txt`), TEL1
`8e5d6965ed` (`tel1.txt`), DEM1 `d520a4785a` (`dem1.txt`), DEP1 `a864dfffc6` (`dep1.txt`), Ruby 4.1.0. DEP1 logs the same
as main.

Is the original error in the production log?

| Page | 8.1 and main | TEL1 | DEM1 |
|---|---|---|---|
| ASCII message, ASCII or non-ASCII template | yes | yes | yes |
| template, message with invalid UTF-8 | no | yes | no |
| non-ASCII template, binary message with a non-ASCII character | no | no | yes |
| controller, binary message re-raised with a non-ASCII message | no | no | yes |
| controller, a single binary, Latin-1 or invalid message | yes | yes | yes |

The visitor gets the app's 500 page in all of them. In development the same rows show the 500 page instead of the
error details. Main also loses the details for any binary message with a non-ASCII character, because the error page's
layout has contained `▶` since `f2fe0f8802`; 8.1 shows them when the page and source are ASCII, and DEP1 does again.
