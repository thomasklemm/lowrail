#!/usr/bin/env bash
# Runs optional_frameworks.rb for each framework with each other gem missing, on both checkouts.
here=$(cd "$(dirname "$0")" && pwd)
gems=$(ls -d "$(ruby -e 'print Gem.dir')"/gems/{globalid,rails-dom-testing,rails-html-sanitizer}-*/lib | tr '\n' ':')
for v in stable base; do
  lib="$(echo "$RAILS_CHECKOUTS/$v"/*/lib | tr ' ' :):$gems"
  for fw in action_controller/railtie action_view/railtie action_mailer/railtie active_job/railtie active_record/railtie active_model/railtie action_cable/engine active_storage/engine action_text/engine action_mailbox/engine rails/test_unit/railtie; do
    for m in activerecord activejob actionview actionpack activemodel actionmailer activestorage actioncable globalid nokogiri minitest activerecord,activejob,activemodel activerecord,activestorage,activejob; do
      echo "$fw without $m: $(ruby -W0 -I"$lib" "$here/optional_frameworks.rb" $fw $m 2>/dev/null | tail -1)"
    done
  done > "$here/runs/optional_frameworks-$v.txt"
done
diff "$here/runs/optional_frameworks-stable.txt" "$here/runs/optional_frameworks-base.txt"
