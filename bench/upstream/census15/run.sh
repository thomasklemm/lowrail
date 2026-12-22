#!/usr/bin/env bash
set -eu
if [[ ! ${C15_CLEAN:-} ]]; then
  exec env -i HOME="$HOME" PATH="$PATH" USER="$USER" LANG=C.UTF-8 C15_CLEAN=1 mise x ruby@4.0.10 -- bash "$0" "$@"
fi
out=$1 apps=$2 phase=$3
main=e83516d0b1378f4c3dab39bc9ef173344f2a3186
old=439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7
args=(--out "$out" --apps "$apps" --jobs 4 --aa)
case $phase in
  alloc|interp|yjit)
    . bench/upstream/census14/heap.sh
    args+=(--ruby 4.0.10)
    if [[ $phase == alloc ]]; then
      tool=script/census prefix=a15
      args+=(--modes interp,yjit)
    else
      tool=script/cpu-census prefix=c15
      args+=(--modes "$phase")
    fi ;;
  master|stats)
    export RUBY_GC_HEAP_INIT_BYTES=33554432 CENSUS_WARMUP=200
    args+=(--ruby "${4:?master Ruby prefix}" --corpus censusz15)
    master_census() { ruby -e 'load "script/census"; ENV.update("PGPORT"=>"5433", "POSTGRES_PORT"=>"5433"); Census.main(ARGV)' "$@"; }
    tool=master_census
    if [[ $phase == master ]]; then
      prefix=b15
      args+=(--modes interp,yjit,zjit)
    else
      prefix=z15
      args+=(--modes zjit --stats='--zjit-exec-mem-size=512 --zjit-mem-size=1024')
    fi ;;
  *) exit 2 ;;
esac
for arm in m old; do
  sha=$main
  if [[ $arm == old ]]; then sha=$old; fi
  "$tool" run "${args[@]}" --label "$prefix$arm" --rails "$sha"
done
