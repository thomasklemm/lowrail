#!/usr/bin/env bash
# Kills generated-app test processes in the 8.x railties runs that live longer than 300 s (parallel-test hang on every Ruby).
while true; do
  for p in $(pgrep -f "bin/rails (t|test)"); do
    e=$(ps -o etimes= -p $p 2>/dev/null) || continue
    [ "${e:-0}" -gt 300 ] && grep -qE "rails-(s8|v8)" /proc/$p/cmdline 2>/dev/null && { echo "$(date -u +%T) kill $p $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-160)" >> ~/src/runs/watchdog.log; kill $p; pkill -P $p; }
  done
  sleep 30
done
