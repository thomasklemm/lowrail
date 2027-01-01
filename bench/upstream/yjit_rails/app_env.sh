# . app_env.sh APP RUBY_PREFIX: script/census's environment for one app copy, for a Ruby built from the same commit as
# the census pin. APP may be ce2-NAME, the heavier pages of ../ce2. Its gems come from the pin's gem directory, because extension and bundle paths match.
pin=$HOME/.local/share/mise/installs/ruby/4.1.0
root=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)
corpus=census; app=$1
if [[ $app == ce2-* ]]; then app=${app#ce2-} corpus=censusce2; export CENSUS_SET=ce2; fi
eval "$(TD1_CORPUS=$corpus TD1_RUBY=$pin "$HOME/.local/share/mise/installs/ruby/4.0.7/bin/ruby" "$root/bench/upstream/td1/env.rb" "$app")"
export PATH=$2/bin:$PATH
if [[ $2 != "$pin" ]]; then export GEM_HOME=$pin/lib/ruby/gems/4.1.0 GEM_PATH=$pin/lib/ruby/gems/4.1.0; fi
