#!/usr/bin/env bash
# run_profiles.sh OUT CPU APP...: profile.sh for each app in turn on one core.
here=$(cd "$(dirname "$0")" && pwd); out=$1 cpu=$2; shift 2
for app in "$@"; do bash "$here/profile.sh" "$out" "$app" "$cpu" || echo "FAILED $app" >> "$out/failed"; done
