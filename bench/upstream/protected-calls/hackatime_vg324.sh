#!/usr/bin/env bash
# Valgrind 3.19 (the pinned brk512 build) crashes in its x86 decoder (dis_ESC_NONE, SIGSEGV) on Hackatime under proto2
# ZJIT; the same Ruby runs every Hackatime workload under ZJIT without Valgrind. Matched pair under system Valgrind
# 3.24.0 instead: master and proto2, ZJIT, twins a/b, order M P P M. Output OUT/vg324-RUBY/hackatime.
here=$(cd "$(dirname "$0")" && pwd); out=${OUT:-/tmp/pc}
export VALGRIND_PREFIX=/usr
for p in master:a proto2:a proto2:b master:b; do
  MASTER=${p%%:*}-fb69fe293b ORDER="zjit:${p##*:}" "$here/lane_vg.sh" cg "$out/vg324-${p%%:*}" - hackatime
done
/home/user/workspace/repo/bench/upstream/census14z/db.sh restore hackatime
echo "VG324 DONE $(date -u +%T)"
