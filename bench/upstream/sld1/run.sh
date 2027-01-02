export PATH=$HOME/.local/share/mise/installs/ruby/4.1.0/bin:$PATH MYSQL_SOCK=$(sudo mariadb -Nse "select @@socket")
S=$1; shift; cd $(mktemp -d)
for n in ${TREES:-r81 r-7c942fbab8 r-7a0bdf9883 r-b5200ac8f2 rails rails-hooks}; do echo "## $n"
if [ $n = r81 ]; then (cd /tmp/r81pg; timeout 100 bundle exec ruby $S "$@" 2>&1 | tail -${TAIL:-6}); else D=$HOME/src/$n; BUNDLE_GEMFILE=$HOME/src/rails/Gemfile timeout 100 bundle exec ruby -I$D/activesupport/lib -I$D/activemodel/lib -I$D/activerecord/lib $S "$@" 2>&1 | tail -${TAIL:-6}; fi; done
