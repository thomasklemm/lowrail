#!/usr/bin/env bash
# slot.sh SLOT APP [RAILS_SPEC]  Makes .corpus/census-SLOT-APP from the census copy (node_modules linked), so that several
# processes can measure one app, and bundles RAILS_SPEC there. Run only one at a time: parallel installs break gems.
set -eu
here=$(cd "$(dirname "$0")" && pwd); cd "$here/../../.."
d=.corpus/census-$1-$2
if [[ ! -d $d ]]; then
  mkdir "$d"; tar -C ".corpus/census-$2" --exclude=./node_modules --exclude=./.git --exclude=./log --exclude=./tmp/cache -cf - . | tar -C "$d" -xf -
  mkdir -p "$d/log" "$d/tmp/cache"
  if [[ -d .corpus/census-$2/node_modules ]]; then ln -s "$PWD/.corpus/census-$2/node_modules" "$d/node_modules"; fi
fi
if [[ ${3:-} ]]; then
  env -i HOME="$HOME" PATH="$HOME/.local/bin:$PATH" USER="$USER" LANG=C.UTF-8 SLOT="$1" mise exec ruby@4.0.7 -- ruby "$here/slot_census.rb" bundle "$2" "$3"
fi
