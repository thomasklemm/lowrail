# Copies a census copy's Rails-main variant Gemfile to one for another local Rails commit, then bundles it.
#   variant.sh COPY_DIR BASE_SHA12 RAILS_REPO SHA RUBY_BIN [SUFFIX]
set -euo pipefail
dir=$(cd "$1" && pwd) base=$2 repo=$3 sha=$4 bin=$5 suffix=${6:-}
src="$dir/Gemfile.census-$base$suffix"
dst="$dir/Gemfile.census-${sha:0:12}$suffix"
[ -e "$dst" ] || sed -E "s|github: \"rails/rails\", ref: \"[0-9a-f]{40}\"|git: \"$repo\", ref: \"$sha\"|" "$src" > "$dst"
grep -c "git: \"$repo\"" "$dst"
[ -e "$dst.lock" ] || cp "$src.lock" "$dst.lock"
cd "$dir" && PATH=$bin:$PATH BUNDLE_GEMFILE="$dst" BUNDLE_FROZEN=false bundle lock --update rails railties actioncable actionmailbox actionmailer actionpack actiontext actionview activejob activemodel activerecord activestorage activesupport --local >/dev/null 2>&1 || (cd "$dir" && PATH=$bin:$PATH BUNDLE_GEMFILE="$dst" BUNDLE_FROZEN=false bundle install --quiet)
cd "$dir" && PATH=$bin:$PATH BUNDLE_GEMFILE="$dst" bundle check >/dev/null && echo "$dst"
