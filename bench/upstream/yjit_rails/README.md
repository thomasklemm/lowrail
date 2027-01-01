# Rails under YJIT, by call site

What Rails code costs whole requests under YJIT: [report](../../../docs/upstream/yjit-rails-round.md). Ruby 4.1.0
(`149c31e378`), Rails main `ec92f1ca33`, census copies set up with `script/census setup --rails ec92f1ca33 --ruby 4.1.0`
([census](../../../docs/upstream/census.md)) and the heavier pages of [ce2](../ce2/README.md).

Two builds of Ruby 4.1.0 from the same source share the census gems:

* `~/rubies/410-fp`: `perf-sites.patch`, configured with `cflags="-fno-omit-frame-pointer"`. The patch makes `--yjit-perf` name each
  compiled range by method, line, instruction and the kind of send.
* `~/rubies/410-stats`: `--enable-yjit=stats`, for the counters.

```bash
cd bench/upstream/yjit_rails
SECONDS_EACH=6 bash run_profiles.sh OUT CPU APP...   # native samples of every workload, 1999 per second
ruby sites.rb OUT sites.json                         # one charge per sample: the nearest compiled Ruby line
ruby rank.rb sites.json lines 40 RAILS/              # also kinds, mechanisms, generic, methods, inclusive, callers
ruby share.rb sites.json '^sum@.*duration\.rb'       # one method with everything below it, per workload
ruby peaks.rb sites.json '^activesupport/' 50        # methods by the workloads where they cost most
ruby below.rb OUT ce2-lobsters '^sum@.*duration\.rb' # what runs below a method
ruby no_frame.rb sites.json                          # the samples that reach no Ruby line
bash counters.sh OUT CPU APP...                      # YJIT's counters per operation; TRACE=all or a counter adds sites
ruby exit_sites.rb OUT 20                            # Rails lines where the traced counter rises
```

`APP` is a census app or `ce2-NAME`. Run one thing at a time per app: a second run on the same copy changes its rows and
makes requests fail. Shares are of CPU samples without the test client; each workload counts the same within its app and each
app the same overall.
