#!/usr/bin/env bash
# run.sh GEM base|head rails81|rails SPEC : runs one spec of the gem on one Rails tree
gem=$1 side=$2 rails=$3 spec=$4
here=$(cd "$(dirname "$0")" && pwd); up=${UP:-/tmp/up}
export PATH=$HOME/.local/share/mise/installs/ruby/${RUBY_V:-4.1.0}/bin:$PATH
export GEM_DIR=$up/$gem RAILS_DIR=$up/$rails KARAFKA_GEM_DIR=$up/$gem
[ "$side" = base ] && export GEM_DIR=$up/$gem-base KARAFKA_GEM_DIR=$up/$gem-base
b=/tmp/bundles/$gem-$side-$rails; mkdir -p $b; cp $here/gemfiles/$gem.rb $b/Gemfile
export BUNDLE_GEMFILE=$b/Gemfile
bundle install --quiet || exit 9
cd $GEM_DIR
case $spec in /*) ;; *) spec=$GEM_DIR/$spec ;; esac
if [ $gem = shoryuken ]; then cd "$(dirname $spec)"; timeout 280 bundle exec ruby $GEM_DIR/bin/scenario $spec
else timeout 280 bundle exec ruby -r $GEM_DIR/spec/integrations_helper.rb $spec; fi
echo "exit $?"
