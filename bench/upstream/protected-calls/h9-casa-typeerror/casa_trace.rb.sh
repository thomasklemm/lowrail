#!/usr/bin/env bash
# casa_trace.rb.sh RUBYNAME [ruby flags...] : runs casa_trace.rb in CASA's census copy (censusz14) with the given Ruby.
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../../.." && pwd)
r=$1; shift
"$root/bench/upstream/census14z/db.sh" restore casa
PATH=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin:$PATH ruby -e '
load File.expand_path("script/census", ARGV.shift)
bin, script, *rest = ARGV
rails = Census.state("censusz14", "casa").fetch("base")
gemfile = Census.variant("censusz14", "casa", rails, bin)
mode = rest.include?("--zjit") ? "zjit" : "interpreter"
env = Census.env_for("casa", bin, rails, gemfile).merge("CENSUS_MODE" => mode)
exit system(env, "bundle", "exec", "ruby", *rest, script, ENV.fetch("N", "30"), chdir: Census.app_dir("censusz14", "casa"))
' "$root" "$HOME/rubies/$r-fb69fe293b/bin" "$here/casa_trace.rb" "$@"
