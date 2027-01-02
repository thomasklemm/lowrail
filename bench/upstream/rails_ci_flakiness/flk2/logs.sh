#!/bin/bash
# reads "BUILD ID" on stdin; saves the cleaned raw log
one() { f=/tmp/bk/logs/$1-$2.log; [ -s $f ] && exit; curl -sL --retry 3 --max-time 60 -A Mozilla/5.0 https://buildkite.com/organizations/rails/pipelines/rails/builds/$1/jobs/$2/download |
 sed 's/\x1b\[[0-9;]*[A-Za-z]//g; s/\x1b_bk;t=[0-9]*\x07//g; s/_bk;t=[0-9]*//g; s/\r//g; s/[\x07\x1b]//g' > $f; }
export -f one; xargs -P 8 -L1 bash -c 'one $0 $1'
