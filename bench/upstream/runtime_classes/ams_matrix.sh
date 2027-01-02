#!/usr/bin/env bash
# Runs active_model_serializers' CI matrix (.github/workflows/ci.yml on 0-10-stable) in the official ruby images.
#   ams_matrix.sh CHECKOUT OUTDIR [PARALLEL]   CHECKOUT: a clone at the commit to test; prints one line per cell
set -uo pipefail
checkout=$(realpath "$1") out=$2 jobs=${3:-3}
mkdir -p "$out" && out=$(realpath "$out")
head=$(git -C "$checkout" rev-parse HEAD)
src=$(mktemp -d) && git clone -q "$(git -C "$checkout" rev-parse --path-format=absolute --git-common-dir)" "$src" && git -C "$src" checkout -q "$head" || exit 1
chmod -R a+rX "$src"
cell() {
  local ruby=$1 rails=$2 log=$out/ruby-$1-rails-$2.log bundler
  case $ruby in 2.4|2.5) bundler=1.17.3 ;; 2.6|2.7) bundler=2.4.22 ;; 3.0) bundler=2.5.23 ;; *) bundler=2.6.9 ;; esac
  # The same gems for every commit: the volume keeps the first resolution's lock file.
  sudo docker run --rm -v "$src:/src:ro" -v "ams-$ruby-$rails:/usr/local/bundle" -e CI=1 -e RAILS_VERSION="$rails" \
    -e LANG=C.UTF-8 "ruby:$ruby" bash -c "
    git config --global --add safe.directory '*'; git clone -q /src /work 2>/dev/null; cd /work; git log -1 --format='commit %H'; ruby -v
    gem install bundler -v $bundler --no-document >/dev/null 2>&1
    [ -f /usr/local/bundle/Gemfile.lock ] && cp /usr/local/bundle/Gemfile.lock .
    bundle _${bundler}_ install --quiet && cp Gemfile.lock /usr/local/bundle/ || { echo INSTALL FAILED; exit 2; }
    grep -E '^    (rails|sqlite3|minitest) \(' Gemfile.lock
    for task in isolated test rubocop; do bundle _${bundler}_ exec rake \$task; echo \"task \$task exit \$?\"; done" >"$log" 2>&1
  printf 'ruby %s\trails %s\t%s\t%s\n' "$ruby" "$rails" \
    "$(grep -E '^[0-9]+ runs' "$log" | tail -1)" "$(grep -E '^task|INSTALL FAILED' "$log" | tr '\n' ' ')"
}
export -f cell; export src out
ruby -ryaml -e 'YAML.load_file(ARGV[0]).dig("jobs", "test", "strategy", "matrix", "include").each { puts _1.values_at("ruby-version", "rails-version").join(" ") }' \
  "$src/.github/workflows/ci.yml" | xargs -P "$jobs" -L1 bash -c 'cell $0 $1' | sort | tee "$out/summary.tsv"
rm -rf "$src"
