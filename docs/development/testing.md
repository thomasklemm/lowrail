# Tests

Two groups of tests remain on main. CI runs them (`.github/workflows/profile.yml` and `scripts.yml`) with
`LOWRAIL_STRICT_GATES=1` or an equivalent zero-skip check; run them the same way locally.

| Group | Files | Needs |
|---|---|---|
| lowrail-profile | `gem/test/profile*_test.rb`, `workloads_test.rb`, `load_hooks_test.rb`, `test_outcomes_test.rb` | Rails, sqlite3, bcrypt, minitest 5.27.0, rspec-core |
| Scripts | `gem/test/{test_helper,pr_queue,ownership,fork_hooks}_test.rb`, `tests/check_secrets.py`, `tests/measurement_env.rb` | Ruby, Python 3, Git, zstd |

Each file must report at least one run and no failure, error or skip, as the workflows check:

```sh
cd gem
ok='^[1-9][0-9]* runs, [0-9]+ assertions, 0 failures, 0 errors, 0 skips$'
for f in test/profile*_test.rb test/workloads_test.rb test/load_hooks_test.rb test/test_outcomes_test.rb; do
  ruby -Ilib -Itest "$f" --seed=1729 | tee /dev/stderr | grep -Eq "$ok" || echo "FAILED: $f"
done
LOWRAIL_STRICT_GATES=1 ruby -Ilib -Itest -e 'ARGV.each { require File.expand_path("test/#{_1}") }' \
  test_helper_test.rb pr_queue_test.rb ownership_test.rb fork_hooks_test.rb | grep -Eq "$ok" || echo FAILED: scripts
cd .. && python3 tests/check_secrets.py && ruby tests/measurement_env.rb
```

## Strict mode

With `LOWRAIL_STRICT_GATES=1` a missing prerequisite (`LowrailTest#missing_prerequisite`) fails the test instead of
skipping it. Every run prints a **Lowrail gate summary** that names each skipped test and its reason. An optional
skip is not coverage.

## Corpus blogs

`script/corpus real-blog` generates the pinned Rails blog from Roundhouse's generator. It refuses an existing
`.corpus/real-blog` whose Gemfile and lock name another Rails release; the app is generated, so delete it and run the
script again.

The lowering engine's gates (`script/gate`, its gem set, the Rails suite gate and the Rust tests) and the request-pairs
driver's tests were removed with the engine; they are at the tag `engine-archive-2026-12-21`
([restoring it](../prototype.md#restoring-the-engine)).
