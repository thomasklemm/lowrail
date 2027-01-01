#!/bin/sh
# run_probe.sh WORKTREE FILE [full]
B=$(dirname "$(readlink -f "$0")")
mkdir -p "$1/rust/rubydex/examples"; cp "$B/probe.rs" "$1/rust/rubydex/examples/"
find "$1/rust/rubydex" -name "*.rs" -exec touch {} +
(cd "$1/rust" && CARGO_TARGET_DIR=$HOME/work/target cargo build -q --example probe 2>&1 | grep -E '^error' -A9)
"$HOME/work/target/debug/examples/probe" "$2" $3
