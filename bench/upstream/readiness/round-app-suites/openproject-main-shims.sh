#!/bin/bash
# openproject-main-shims.sh: what stops or hides most of OpenProject on main (docs/upstream/app-suites.md, SP1 and OP2 to
# OP6). Main's tree only.
set -euo pipefail
git apply "$READINESS_MANIFEST_DIR/round-app-suites/openproject-main-classify.patch"                     # OP2, OP5
sed -i 's/ActionMailer::Base.default_url_options.clone/ActionMailer::Base.default_url_options.dup/' lib_static/open_project/static_routing.rb # SP1
grep -q 'default_url_options.dup' lib_static/open_project/static_routing.rb
cat > config/initializers/00_readiness_main.rb <<'RUBY'
ActiveModel::Validations.define_method(:validation_context=) { |context| context_for_validation.context = context } # OP3
String.define_method(:mb_chars) { self }                                                                            # OP4
Statesman::Adapters::ActiveRecord.define_method(:association_join_primary_key) { |reflection| reflection.foreign_key }   # OP6
RUBY
