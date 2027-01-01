#!/usr/bin/env bash
# setup.sh READY_FILE APP...  Census copies on the main pin; appends "APP exit N" for census16/queue.rb.
set -u
if [[ ! ${R82_CLEAN:-} ]]; then exec env -i HOME="$HOME" PATH="$HOME/.local/bin:$PATH" USER="$USER" LANG=C.UTF-8 R82_CLEAN=1 bash "$0" "$@"; fi
ready=$1; shift
cd "$(dirname "$0")/../../.."
main=e0ab9a5c5961f05cf576670078cf138cebaa9cbb
for app in "$@"; do
  overlays=(); if [[ $app == writebook ]]; then overlays=(--ruby-overlays fixtures/corpus/frontier-master); fi
  mise exec ruby@4.0.7 -- script/census setup --rails "$main" --ruby 4.1.0 --apps "$app" "${overlays[@]}" > "/tmp/setup-$app.log" 2>&1
  echo "$app exit $?" >> "$ready"
done
