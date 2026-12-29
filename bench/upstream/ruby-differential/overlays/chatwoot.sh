#!/usr/bin/env bash
# Ruby 4.1 removed Data_Wrap_Struct and RData, which commonmarker 0.23.12 (the last 0.x) uses, and no release or
# upstream branch builds. Port the copy script/corpus vendors to typed data, in vendor/f1 so each Ruby has its build.
# script/corpus compiles the unported copy first, so set Chatwoot up with --ruby 4.0.10.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p vendor/f1
mv vendor/commonmarker vendor/f1/commonmarker
patch -d vendor/f1/commonmarker -p1 -s -i "$here/commonmarker-0.23.12-typed-data.patch"
sed -i "s|path: 'vendor/commonmarker'|path: 'vendor/f1/commonmarker'|" Gemfile
sed -i 's|remote: vendor/commonmarker|remote: vendor/f1/commonmarker|' Gemfile.lock
(cd vendor/f1/commonmarker/ext/commonmarker && make -s clean && ruby extconf.rb > /dev/null && make -s -j4 > /dev/null 2>&1 && cp commonmarker.so ../../lib/commonmarker/)
