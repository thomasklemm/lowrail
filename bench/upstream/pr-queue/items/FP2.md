---
id: FP2
repo: rails/rails
kind: fix
area: Action Cable channel tests
thread: T-01a2c7f7-4ba5-7482-9885-ccb85066af2c
base: main
impact: "A presence stream sending true then false leaves transmissions.last reporting true. The socket has both messages on main and the connection stub has both on 8-1-stable."
evidence: [bench/upstream/forgotten-places-1230/channel.rb, docs/upstream/forgotten-places-1230.md]
rank: 3
state: held
note: "Held unbuilt. transmit documents a hash and we found no ordinary channel sending bare false."
passes: []
---

# Keep false messages in channel test transmissions

## For Thomas

`transmit true; transmit false` sends both frames. `transmissions` uses `filter_map` on the payload to remove subscription confirmations and also removes the second message. `deliver_broadcast` with the default stream handler on main reproduces this without calling `transmit` directly. See the linked search record for ownership and scope.
