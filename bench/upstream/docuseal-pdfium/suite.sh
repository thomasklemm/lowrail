#!/usr/bin/env bash
# suite.sh LABEL GEMFILE_SUFFIX RUBY [rspec args]: Docuseal's whole suite (system specs in headless Chrome) on one Rails
# tree, from a copy in .corpus/$COPY (default tests-docuseal). JIT= adds Ruby flags (--yjit, --zjit, -W:deprecated,
# -r.../pdfium_calls.rb). Per-test outcomes and the log go to .lowrail/private/docuseal-pdfium/LABEL.
set -euo pipefail
label=${1:?label} sha=${2:?gemfile suffix} ruby=${3:?ruby}; shift 3
[[ $label =~ ^[A-Za-z0-9._-]+$ ]] || { echo "suite.sh: bad label $label" >&2; exit 2; }
root=$(cd "$(dirname "$0")/../../.." && pwd)
dir=$root/.corpus/${COPY:-tests-docuseal}
out=$root/.lowrail/private/docuseal-pdfium/$label
rm -rf "$out"; mkdir -p "$out"
bin="$(mise where ruby@$ruby)/bin"
export PATH="$bin:$PATH" BUNDLE_GEMFILE="$dir/Gemfile.census-$sha" BUNDLE_FROZEN=true
export RAILS_ENV=test RACK_ENV=test DATABASE_URL="postgres:///lw_docuseal_$label" REDIS_URL=redis://localhost:6379/9
export SECRET_KEY_BASE=$(printf 'census%.0s' {1..16}) TZ=UTC
export BROWSER_PATH=${BROWSER_PATH:-$(ls -d "$HOME"/.agent-browser/browsers/chrome-*/chrome | sort -V | tail -1)}
[ -x "$BROWSER_PATH" ] || { echo "suite.sh: no Chrome; set BROWSER_PATH" >&2; exit 2; }
unset GEM_HOME GEM_PATH RUBYOPT RUBY_YJIT_ENABLE RUBY_ZJIT_ENABLE
cd "$dir"
{ ruby ${JIT:-} -e "p RubyVM::YJIT.enabled? rescue nil; p RubyVM::ZJIT.enabled? rescue nil"; ruby -v; bundle exec ruby -e 'puts "rails #{Gem.loaded_specs["rails"].version} #{Gem.loaded_specs["rails"].source.revision rescue nil}"'; } > "$out/meta.txt" 2>&1
bundle exec rails db:drop db:create db:schema:load > "$out/db.log" 2>&1 || { echo "suite.sh: db setup failed, see $out/db.log" >&2; exit 2; }
start=$(date +%s)
RUBYOPT="${JIT:-} -r$root/script/test_outcomes.rb" TEST_OUTCOMES="$out/outcomes.json" \
  bundle exec rspec --order defined --format progress "$@" > "$out/rspec.log" 2>&1 && code=0 || code=$?
echo "exit=$code seconds=$(( $(date +%s) - start ))" >> "$out/meta.txt"
tail -5 "$out/rspec.log"
exit "$code"
