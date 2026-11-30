#!/usr/bin/env bash
# RF1 mutants on ~/w/rails-rf1: each must fail the lookup_context tests that guard it.
export PATH=$HOME/.local/bin:$PATH
cd ~/w/rails-rf1/actionview
f=lib/action_view/lookup_context.rb
cp $f /tmp/rf1/lc.orig
run() { mise exec ruby@4.0.10 -- bundle exec ruby -Itest -Ilib test/template/lookup_context_test.rb -n "/invalid|before_ActionView/" 2>&1 | grep -E 'runs,|Expected|Actual|^[-+]"|expected but' | head -6; }
echo "== branch"; run
mut() { echo "== mutant: $1"; python3 -c "import sys;p='$f';s=open(p).read();o,n=sys.argv[1],sys.argv[2];assert o in s;open(p,'w').write(s.replace(o,n,1))" "$2" "$3"; run; cp /tmp/rf1/lc.orig $f; }
mut "validate before de-duplicating (the 2026-11-30 bb3ef0c04e shape)" $'        values.uniq!\n\n        Template.validate_formats(values)\n' $'        Template.validate_formats(values)\n'
mut "skip validation when */* is present" $'        Template.validate_formats(values)\n' $'        Template.validate_formats(values) unless defaults\n'
mut "read defaults after validating" $'        defaults = default_formats if values.delete "*/*"\n        values.uniq!\n\n        Template.validate_formats(values)\n' $'        star = values.delete "*/*"\n        values.uniq!\n\n        Template.validate_formats(values)\n        defaults = default_formats if star\n'
git -C ~/w/rails-rf1 diff --stat
