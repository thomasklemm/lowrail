#!/bin/bash
# usage: builds.sh FROM TO ; one TSV line per build in /tmp/bk/b/N.tsv
mkdir -p /tmp/bk/b
one() { n=$1; [ -s /tmp/bk/b/$n.tsv ] && exit; curl -sL --retry 3 --max-time 30 -A Mozilla/5.0 https://buildkite.com/rails/rails/builds/$n.json |
 jq -r '[.number,.state,.branch_name,(.pull_request.id//"-"),.commit_id[0:12],(.created_at//.started_at//"-"),(.message//""|split("\n")[0])]|@tsv' > /tmp/bk/b/$n.tsv 2>/dev/null; }
export -f one; seq $1 $2 | xargs -P 10 -I{} bash -c 'one {}'
