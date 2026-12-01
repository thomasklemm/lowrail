<!-- Draft only, never reviewed: RF2 paused by Thomas on 2026-12-01. -->
Walk the event reporter's subscribers once per structured event

Structured event handlers that skip unused payloads call `emitting?` first, and `notify` then scans the subscribers again: every filter, and `consumes?` until one consumes. A request logged at `:info` does this for both of its request events. The other handlers build their payload even when nobody consumes it, so with the logger at `:warn` every Active Job event builds one for nothing.

This adds an internal `notify_lazily`, reached through a private `emit_event_lazily`, that scans the subscribers once and calls a block for the payload only when some subscriber consumes the event. Every handler that isn't debug-only builds its payload in that block. Neither method takes a keyword splat, which would allocate a Hash for each event; `notify` and `emit_event` are unchanged. A payload that raises while being built is now reported with the event's name as its source.

Time per request in a new `rails new --api` app in production with logging as generated, for two JSON actions without a database (`render json:` of a small Hash), Ruby master with ZJIT:

| | main | this change |
| --- | ---: | ---: |
| `GET /ok` | 192.6 µs | 186.1 µs (−3.6%) |
| `GET /items/42` | 214.5 µs | 207.8 µs (−2.9%) |

YJIT_LINE

Enqueuing and performing a job with the logger at `:warn` takes 6–8% fewer instructions and allocates 6–14 fewer objects. Pages that query a database and render views gain much less, about 0.2% of their instructions in three open-source apps, and requests with logging off take no measurable extra time.
