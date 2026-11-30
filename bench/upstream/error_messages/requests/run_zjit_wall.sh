#!/usr/bin/env bash
L=/home/user/workspace/repo/bench/upstream/error_messages/requests/zjit_wall_lane.sh
O=/home/user/workspace/repo/.lowrail/private/em1-zwall
$L $O 3 blog "POST article invalid (422)" 20
$L $O 3 redprints-cfp "POST proposal invalid (Inertia errors)" 20
$L $O 3 react-starter-kit "PATCH profile invalid (Inertia errors)" 20
echo ZWALLDONE
