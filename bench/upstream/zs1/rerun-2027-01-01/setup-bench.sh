#!/usr/bin/env bash
# ruby-bench ad736c2140 with lobsters, railsbench and shipit on Rails main 8217632cf8 by path, as in the
# 2026-11-25 measurement, plus the two small ZS1 benchmarks. Gems are installed into each of the three Rubies.
#   setup-bench.sh LOWRAIL_ROOT
set -euo pipefail
root=$(cd "$1" && pwd); rb=$HOME/w/rb; rails=$HOME/w/rails-main
base=$HOME/.local/share/mise/installs/ruby/4.0.7/bin
unset RUBYOPT
[ -d "$rails" ] || git -C "$HOME/src/rails" worktree add -q --detach "$rails" 8217632cf8
cd "$rb"
git checkout -q -- benchmarks
mkdir -p benchmarks/attr-read benchmarks/symbol-block
cp "$root/bench/upstream/zs1/attr_read_benchmark.rb" benchmarks/attr-read/benchmark.rb
cp "$root/bench/upstream/zs1/symbol_block_benchmark.rb" benchmarks/symbol-block/benchmark.rb
cp "$root/fixtures/corpus/ruby-master-round-2/census_typedstore_rails_main.rb" benchmarks/lobsters/config/initializers/
if [ ! -d benchmarks/shipit/vendor/shipit-engine ]; then
  (cd benchmarks/shipit/vendor; export PATH=$base:$PATH
   gem fetch shipit-engine -v 0.45.0; gem unpack shipit-engine-0.45.0.gem; mv shipit-engine-0.45.0 shipit-engine
   gem spec shipit-engine-0.45.0.gem --ruby > shipit-engine/shipit-engine.gemspec; rm shipit-engine-0.45.0.gem
   cd shipit-engine; patch -p1 < "$root/bench/upstream/index_with_ruby_bench/shipit-engine-review_stack.patch" || patch -p4 < "$root/bench/upstream/index_with_ruby_bench/shipit-engine-review_stack.patch")
fi
for b in railsbench lobsters shipit; do
  d=benchmarks/$b
  "$base/ruby" -e 'src = File.read(ARGV[0])
    src.sub!(/gem rails_gem, .~> 8\.\d.\n/) { "gem rails_gem, path: #{ARGV[1].dump}\n" } or
      src.sub!(/^gem ["\x27]rails["\x27], [^\n]*\n/) { "gem \"rails\", path: #{ARGV[1].dump}\n" } or abort "no Rails line in #{ARGV[0]}"
    src.sub!(/^gem ["\x27]shipit-engine["\x27][^\n]*\n/) { "gem \"shipit-engine\", path: \"vendor/shipit-engine\"\n" }
    src << "gem \"prism\"\n" unless src.match?(/^gem ["\x27]prism/)
    File.write(ARGV[0], src)' "$d/Gemfile" "$rails"
  sed -i 's/config.load_defaults .*/config.load_defaults "8.1"/' "$d/config/application.rb"
  sed -i 's/^\( *\)pool: \(.*\)$/\1pool: \2\n\1reaping_frequency: 0\n\1verify_timeout: 1000000/' "$d/config/database.yml"
  for arm in master aa head; do
    (cd "$d" && PATH=$HOME/rb/$arm/bin:$PATH bundle install) > "/tmp/bundle-$b-$arm.log" 2>&1 || { tail -30 "/tmp/bundle-$b-$arm.log"; exit 1; }
  done
done
for b in railsbench lobsters shipit; do grep -q '^    activerecord (8.2.0.alpha)' "benchmarks/$b/Gemfile.lock" || { echo "$b is not on Rails main"; exit 1; }; done
for arm in master aa head; do echo "$arm $(ls "$HOME/rb/$arm/lib/ruby/gems/"*/gems | sort | sha256sum) $(ls "$HOME/rb/$arm/lib/ruby/gems/"*/bundler/gems 2>/dev/null | wc -l)"; done
git status --short; git diff --stat
# Bundler leaves railsbench's activerecord-jdbc-adapter checkout under the first Ruby only; without it in all three,
# bundler/fiddle resolution differs between builds (docs/upstream/zjit-symbol-block.md, 2026-11-25).
for arm in aa head; do cp -a "$HOME/rb/master/lib/ruby/gems/4.1.0+8/bundler" "$HOME/rb/$arm/lib/ruby/gems/4.1.0+8/"; done
for arm in aa head; do cp -a "$HOME/rb/master/lib/ruby/gems/4.1.0+8/cache/bundler" "$HOME/rb/$arm/lib/ruby/gems/4.1.0+8/cache/"; done
# The harnesses of lockstep.rb and cg-warm.sh, one copy of ruby-bench per build for them and for stats.sh, and the
# Callgrind extension (needs script/bench-valgrind ~/w/vg319brk).
here=$root/bench/upstream/zs1/rerun-2027-01-01
cp "$here/lockstep_harness.rb" harness/lockstep.rb
cp "$here/cgwarm_harness.rb" harness/cgwarm.rb
for arm in master aa head; do
  cp -a "$rb" "$rb-$arm"
  mkdir -p "$HOME/w/cgext/$arm"; cp "$root/bench/callgrind.c" "$HOME/w/cgext/"
  (cd "$HOME/w/cgext/$arm"; export CPATH=$HOME/w/vg319brk/include
   "$HOME/rb/$arm/bin/ruby" -rmkmf -e '$srcs = ["../callgrind.c"]; $objs = ["callgrind.o"]; $VPATH << ".."; create_makefile("lowrail_callgrind")'; make)
done
