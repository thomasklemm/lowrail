#!/bin/bash
# installs one bundle, then copies its lock to the other tree with only the paths changed
export BUNDLE_PATH=/tmp/kw/gems
for s in aj sq; do
  for l in fix base; do
    export RAILS=$HOME/src/bisect/job$l SQ=$HOME/src/bisect/sq-$l BUNDLE_GEMFILE=/tmp/kw/$l/$s/Gemfile
    [ $l = base ] && sed "s#bisect/jobfix#bisect/jobbase#; s#bisect/sq-fix#bisect/sq-base#" /tmp/kw/fix/$s/Gemfile.lock > /tmp/kw/base/$s/Gemfile.lock
    echo "== $s $l"; mise exec ruby@4.1.0 -- bundle install --jobs 6 2>&1 | tail -4
  done
  diff /tmp/kw/{base,fix}/$s/Gemfile.lock
done
echo INSTALLED
