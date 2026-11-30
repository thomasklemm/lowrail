#!/usr/bin/env bash
# Census 14z allocation and stats phases, one label at a time, every app from its database snapshot.
#   phases.sh OUT [alloc] [zstats] [ystats]
# alloc:  c14a, c14a2   interpreter and ZJIT objects per operation (CENSUS_WARMUP=200, ZJIT at default memory).
# zstats: c14z1, c14z2  ZJIT --zjit-stats with sampled exit and fallback traces, 512/1024 MiB (F1's f1u1/f1u2).
# ystats: c14y1, c14y2  YJIT --yjit-stats on the same build, for the same windows.
set -uo pipefail
out=$1; shift
root=/home/user/workspace/repo
cd "$root"
ruby=$HOME/rubies/${MASTER:-master-0d399335b7}/bin
APPS=blog,writebook,pingcrm,redprints-cfp,react-starter-kit,casa,hackatime
Z="--zjit-exec-mem-size=512 --zjit-mem-size=1024"
T="--zjit-trace-exits --zjit-trace-exits-sample-rate=20 --zjit-trace-fallbacks-sample-rate=20"
export PATH=$(~/.local/bin/mise where ruby@4.0.9)/bin:$PATH RUBY_GC_HEAP_INIT_BYTES=33554432 CENSUS_WARMUP=200
restore() { for a in ${APPS//,/ }; do bench/upstream/census14z/db.sh restore "$a" > /dev/null; done; }
step() { echo "== $* $(date -u +%T)"; restore; "$@"; echo "exit $? $(date -u +%T)"; }
traces() { # LABEL: move this label's traces next to its JSONs
  mkdir -p "$out/$1/traces"
  for j in "$out/$1"/*-zjit.json; do
    pid=$("$ruby/ruby" -rjson -e 'print JSON.parse(File.read(ARGV[0]))["pid"]' "$j")
    [ -f "/tmp/perfetto-$pid.fxt" ] && mv "/tmp/perfetto-$pid.fxt" "$out/$1/traces/$(basename "$j" -zjit.json).fxt"
  done
}
for phase in "$@"; do
  case $phase in
  alloc)
    for l in c14a c14a2; do step script/census run --label $l --corpus censusz14 --ruby "$ruby" --modes interp,zjit --apps $APPS --jobs 7 --out "$out"; done ;;
  zstats)
    for l in c14z1 c14z2; do step script/census run --label $l --corpus censusz14 --ruby "$ruby" --modes zjit --apps $APPS --jobs 7 --stats="$Z $T" --out "$out"; traces $l; done ;;
  ystats)
    for l in c14y1 c14y2; do step script/census run --label $l --corpus censusz14 --ruby "$ruby" --modes yjit --apps $APPS --jobs 7 --stats --out "$out"; done ;;
  esac
done
echo PHASESDONE
