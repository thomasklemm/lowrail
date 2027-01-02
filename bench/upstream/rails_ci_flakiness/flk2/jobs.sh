#!/bin/bash
# reads build numbers on stdin; keeps failed or retried script jobs (one JSON per line) in /tmp/bk/j/N.jsonl,
# and per-suite sibling counts in /tmp/bk/j/N.names
mkdir -p /tmp/bk/j
one() { n=$1; [ -e /tmp/bk/j/$n.done ] && exit; t=$(mktemp)
 curl -sL --retry 3 --max-time 60 -A Mozilla/5.0 https://buildkite.com/rails/rails/builds/$n/data/jobs.json -o $t
 jq -e .records $t >/dev/null 2>&1 || { rm $t; exit; }
 jq -c '.records[]|select(.type=="script" and .passed==false and .state!="canceled" and .state!="skipped")|{b:.build_number,id,name:(.name//.step_key),group:.group_label,exit:.exit_status,soft:.soft_failed,state,retried:(.retried_in_job_uuid!=null),rtype:.retry_type,pi:.parallel_group_index,started_at,finished_at,more:false}' $t > /tmp/bk/j/$n.jsonl
 jq -r '.records[]|select(.type=="script")|[(.name//.step_key//"?"),.group_label//"",.passed,.state]|@tsv' $t > /tmp/bk/j/$n.names
 jq -e .has_next_page $t >/dev/null && echo $n >> /tmp/bk/more
 touch /tmp/bk/j/$n.done; rm $t; }
export -f one; xargs -P 8 -I{} bash -c 'one {}'
