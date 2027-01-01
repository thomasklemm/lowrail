#!/bin/bash
# ir.sh DIR LABEL:TARGETDIR... : callgrind instructions inside Resolver::resolve
c=$1; shift
for k in "$@"; do b=$HOME/work/${k##*:}/release/examples/corpus
 s=do_resolve
 (valgrind --tool=callgrind --callgrind-out-file=/tmp/cg-$(basename $c)-${k%%:*} --toggle-collect="$s" $b $c 2>&1 | grep -E 'Collected' | sed "s/^.*Collected/$(basename $c) ${k%%:*} [$s]/") & done; wait
