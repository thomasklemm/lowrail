# usage: . env.sh LABEL  -> sets PATH, BUNDLE_PATH, ports for that Ruby
case $1 in
  r4010) RB=$HOME/.local/share/mise/installs/ruby/4.0.10/bin RP=6380 MP=11212 ;;
  preview2) RB=$HOME/rubies/preview2/bin RP=6381 MP=11213 ;;
  master) RB=$HOME/rubies/master/bin RP=6382 MP=11214 ;;
  v410) RB=$HOME/rubies/v410/bin RP=6383 MP=11215 ;;
esac
export PATH=$RB:/usr/lib/postgresql/17/bin:$HOME/.cargo/bin:/usr/local/bin:/usr/bin:/bin
export BUNDLE_PATH=$HOME/src/bundle-$1 RP MP GEM_HOME=$HOME/src/gemhome-$1 GEM_PATH=
export PATH=$GEM_HOME/bin:$PATH
[ "$1" != r4010 ] && export BUNDLER_VERSION=4.0.12
