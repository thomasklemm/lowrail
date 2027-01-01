#!/usr/bin/env bash
# profile.sh OUT APP CPU: native samples of each workload under YJIT, named by call site (perf-sites.patch on Ruby 4.1.0).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd) out=$(realpath -m "$1") label=$2 cpu=$3
mkdir -p "$out"; [[ ! -e $out/$label.json ]] || exit 0
. "$here/app_env.sh" "$label" "${FP_RUBY:-$HOME/rubies/410-fp}"
export CENSUS_MODE=yjit YR_FLAGS="--yjit --yjit-perf=codegen --yjit-perf=fp"
fifo=$(mktemp -d); mkfifo "$fifo/ctl" "$fifo/ack"; chmod 755 "$fifo"; chmod 666 "$fifo"/*
taskset -c "$cpu" bundle exec ruby $YR_FLAGS "$here/windows.rb" "$app" "$out/$label.json" "$fifo/ctl" "$fifo/ack" > "$out/$label.log" 2>&1 &
pid=$!
sleep 8 # past bundle exec, which can end a perf that attached before it
sudo perf record -e cpu-clock -F "${FREQ:-1999}" -k mono -g -p "$pid" -D -1 --control "fifo:$fifo/ctl,$fifo/ack" -o "$out/$label.data" > "$out/$label.perf.log" 2>&1 &
wait "$pid"; sleep 2; wait || true
sudo chown "$USER" "$out/$label.data"
perf script -i "$out/$label.data" -F comm,tid,time,ip,sym,dso 2> /dev/null | zstd -q -o "$out/$label.script.zst"
zstd -q "/tmp/perf-$pid.map" -o "$out/$label.map.zst" # perf misses most of YJIT's pages, so sites.rb resolves them
rm -rf "$fifo" "$out/$label.data" "/tmp/perf-$pid.map"
