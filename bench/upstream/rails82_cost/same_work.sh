#!/usr/bin/env bash
# same_work.sh OUT APP...  same_work.rb on 8.1.4.1, main and 8.1.4.1 again (the control), natively, interpreter.
set -u
if [[ ! ${R82_CLEAN:-} ]]; then exec env -i HOME="$HOME" PATH="$HOME/.local/bin:$PATH" USER="$USER" LANG=C.UTF-8 R82_CLEAN=1 bash "$0" "$@"; fi
here=$(cd "$(dirname "$0")" && pwd); out=$1; shift
mkdir -p "$out"; cd "$here/../../.."
for app in "$@"; do
  mise exec ruby@4.0.7 -- ruby "$here/in_app.rb" "$app" 3f290b759c8e2ffe7c257951b1255740751355e4 "$here/same_work.rb" "$out/$app-s81.json"
  mise exec ruby@4.0.7 -- ruby "$here/in_app.rb" "$app" e0ab9a5c5961f05cf576670078cf138cebaa9cbb "$here/same_work.rb" "$out/$app-main.json"
  mise exec ruby@4.0.7 -- ruby "$here/in_app.rb" "$app" 3f290b759c8e2ffe7c257951b1255740751355e4 "$here/same_work.rb" "$out/$app-s81b.json"
done
