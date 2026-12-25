#!/usr/bin/env bash
# Rails main's attribute readers vs activerecord-typedstore 1.6.0 (prefers_color_scheme): CE2's census initializer.
set -e
patch -p1 --forward --silent -i "$(dirname "$0")/../../../../fixtures/corpus/ce2/lobsters.patch"
