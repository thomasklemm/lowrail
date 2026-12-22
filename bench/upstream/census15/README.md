# Reproduce census 15

[Results and caveats](../../../docs/upstream/rails-main-census-2026-12-22.md). Use disposable app copies and local
databases only. Start with census 14's [setup](../census14/setup.sh), the corpus pins in `script/corpus`, PostgreSQL
17 on 5432 (peer auth), Redis and memcached. Build the sampler with `script/cpu-census build`. From Lowrail's root,
in a clean shell with Ruby 4.0.10, set `out` to an absolute, empty output directory.

```sh
c=bench/upstream/census15
main=e83516d0b1378f4c3dab39bc9ef173344f2a3186
old=439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7
apps=blog,writebook,codetriage,pingcrm,redprints-cfp,react-starter-kit,casa,hackatime
script/census setup --rails "$main" --ruby 4.0.10 --apps "$apps" --ruby-overlays "$c"
patch -d .corpus/census-redprints-cfp -p1 < "$c/deadline.patch"
for phase in interp yjit alloc; do bash "$c/run.sh" "$out/stable" "$apps" "$phase"; done
for mode in interpreter yjit; do
  ruby "$c/compare.rb" "$out/stable" "$mode" c15old c15old2 c15m c15m2
  ruby "$c/compare.rb" "$out/stable" "$mode" a15old a15old2 a15m a15m2
done
```

`codetriage.patch` selects the local socket and removes the retired time-zone setting. The Redprints submission
deadline passed on Dec 14. Apply the deadline patch before exercising the form (if setup stops at the workload
check, apply it there). Both arms use the same fixtures. The commands show sequential lanes. In the archive,
independent app groups ran concurrently and their `meta.json` files have group suffixes. Casa and Hackatime
YJIT ran on private copies of the same seeded databases, separate from the interpreter and allocation lanes.

## Supplementary interpreter runs

Use separate `script/census setup --ruby 4.0.10 --rails "$main"` copies. Set `CENSUS_SET` for setup **and** run:
`background` for blog and Writebook (`--corpus censusbg15`), `ce2` for blog (`--corpus censusce2 --ruby-overlays
bench/upstream/ce2/overlays`, [CE2](../ce2/README.md)). The picture editor was measured separately with `--only
"GET picture edit"`. For the original background mix omit the editor. Run in a clean shell, not through `run.sh`
which clears its environment. Example:

```sh
. bench/upstream/census14/heap.sh
for ref in "$main" "$old"; do
  CENSUS_SET=ce2 script/cpu-census run --apps blog --corpus censusce2 --ruby 4.0.10 --modes interp \
    --out "$out/ce2" --rails "$ref" --label "c${ref:0:4}" --aa
done
ruby "$c/compare.rb" "$out/ce2" interpreter c439a c439a2 ce835 ce8352
```

For a merge comparison substitute the two refs from the report, with `--only` from that pair's metadata.
`extra/delta` and `extra/em` use an ordinary blog (`censusdelta`), `extra/as`, `extra/check` and `extra/page` use
the background copy. For worker runs set up `--corpus censusboot15 --apps blog,writebook,react-starter-kit` with
no workload override. `warm` repeats with the disk compilation cache populated, still forking a new worker each time.

```sh
ruby "$c/fork.rb" "$out/boot" blog writebook react-starter-kit
ruby "$c/fork.rb" "$out/slots" --slots blog writebook react-starter-kit
ruby "$c/fork.rb" "$out/warm" --slots blog react-starter-kit
ruby "$c/workers.rb" "$out/boot" "$out/slots" "$out/warm"
```

## Ruby master

Build `cfdfa07f787008ee7bcba53d7532694a820d2c56` with `--enable-zjit --enable-yjit --disable-install-doc
optflags=-O3` and Ruby 4.0.10 as baseruby. Set `master` to its install prefix. Use a second disposable PostgreSQL
cluster on 5433. Set both port variables **after** loading the driver. Patch Redprints in this copy too.

```sh
zapps=blog,writebook,pingcrm,redprints-cfp,react-starter-kit,casa,hackatime
ruby -e 'load "script/census"; ENV.update("PGPORT"=>"5433", "POSTGRES_PORT"=>"5433"); Census.main(ARGV)' \
  setup --rails "$main" --ruby "$master" --corpus censusz15 --apps "$zapps" --ruby-overlays fixtures/corpus/frontier-master
patch -d .corpus/censusz15-redprints-cfp -p1 < "$c/deadline.patch"
for phase in stats master; do bash "$c/run.sh" "$out/master" "$zapps" "$phase" "$master"; done
ruby "$c/compare.rb" "$out/master" zjit b15old b15old2 b15m b15m2
```

For Callgrind set `CGEXT` to the `bench/callgrind.c` extension built with master and `VALGRIND_PREFIX` to the
`script/bench-valgrind` install. Run `bash "$c/zjit.sh" "$out/master/cg" APP "$master"` once per app on fresh
fixtures. **This replaces the disposable databases on port 5433 from snapshots between arms.** Inspect
`attempts[].gate` before reading any totals. No mix passed here.

## AIP1

Apply `AIP1.patch` to a checkout at `$main`. Set `base` and `candidate` to absolute checkout paths. `price.rb`
uses the census sampler extension, e.g. `export CENSUS_CPU_EXT=$(echo "$out"/boot/sampler-*/census_cpu_sampler.so)`.
Run it twice per mode (`--disable-yjit`, `--yjit`) under the patched `valgrind --tool=callgrind --instr-atstart=no`.
The projection uses the actual five- and six-column counts in `pair/cardinality.txt`.

```sh
script/upstream-bench --out "$out/exact" --base "$base" --candidate "$candidate" \
  --gems activesupport,activemodel,activerecord --with sqlite3 --ruby 4.0.10 --valgrind "$vg" \
  --modes interp --warmup 400 -n 100 "$c/aip1.rb"
for arm in base candidate; do
  BUNDLE_GEMFILE="$out/exact/$arm/Gemfile" bundle exec ruby "$c/reentrant.rb" > "$out/$arm.probe"
done
diff -u "$out/base.probe" "$out/candidate.probe"
```

`vg` is the `script/bench-valgrind` prefix. Each benchmark directory keeps the worker commands. Repeat the CE2
run with `--rails "$candidate@$(git -C "$candidate" rev-parse HEAD)" --label pairs` against `ce835` and `ce8352`.
The archive replaces absolute checkout, home and scratch paths with `LOWRAIL`, `HOME`, `RUN` and `TMP`.
