# CSL1, a controller's own CSRF warning setting

`warnings.rb` sends a blocked `POST` and a blocked script `GET` for each combination of the setting on
`ActionController::Base` and on one controller. Rails 8-1-stable `67d2846e2d`, main `d0b049e313`, fix `9abff1724f`, Ruby 4.1.0.

| Base | Controller | 8.1 (POST, GET) | main | fix |
|---|---|---|---|---|
| true | false | 0, 0 | 2, 1 | 0, 0 |
| true | true | 1, 1 | 2, 1 | 2, 1 |
| false | false | 0, 0 | 0, 0 | 0, 0 |
| false | true | 1, 1 | 0, 0 | 2, 1 |

The second warning for `POST` on main is the new message about falling back to the token. Every request is blocked in
every row. Other subscribers get the same events with and without the fix (`*-observer.txt`).

```
for v in stable base rails; do ruby -W0 -I$(echo $v/*/lib | tr ' ' :) warnings.rb > runs/$v.txt 2>/dev/null; done
OBSERVER=1 ruby -W0 -I$(echo rails/*/lib | tr ' ' :) warnings.rb > runs/rails-observer.txt 2>/dev/null
```
