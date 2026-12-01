#!/usr/bin/env bash
# Run lookup_context_test (at the test file given as $1's tree) against mutants of formats=.
set -u
export PATH=$(~/.local/bin/mise where ruby@4.0.9)/bin:$PATH
cd ~/rf1/rails
f=actionview/lib/action_view/lookup_context.rb
cp $f /tmp/lc.orig
run() { echo "== $1"; (cd actionview && bundle exec ruby -Itest -Ilib test/template/lookup_context_test.rb 2>&1 | grep -E "runs,|Failure:|Error:" -A2 | grep -vE "^--$" | head -12); }
mutate() { ruby -e 'f,o,n=ARGV; s=File.read(f); abort "nomatch" unless s.include?(o); File.write(f, s.sub(o,n))' "$f" "$1" "$2"; }
run head
cp /tmp/lc.orig $f; git show upstream/main:$f > $f; run main
cp /tmp/lc.orig $f
mutate '        defaults = default_formats if values.delete "*/*"
        values.uniq!

        Template.validate_formats(values)

        if defaults
          values.concat(defaults)' '        star = values.delete "*/*"
        values.uniq!

        Template.validate_formats(values)

        if star
          values.concat(default_formats)'
run M1-defaults-read-after-validate
cp /tmp/lc.orig $f
mutate '        values.uniq!

        Template.validate_formats(values)' '        Template.validate_formats(values)'
run M2-validate-before-uniq
cp /tmp/lc.orig $f
mutate '          values.concat(defaults)
          values.uniq!' '          values.concat(defaults)'
run M3-no-uniq-after-concat
cp /tmp/lc.orig $f
mutate '        Template.validate_formats(values)' '        Template.validate_formats(values) unless defaults'
run M4-skip-validation-with-star
cp /tmp/lc.orig $f
