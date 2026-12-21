# Raw runs

Lowrail keeps summaries, small readable results, commands and inputs needed by tests or scripts.
[lowrail-data](https://github.com/thomasklemm/lowrail-data) holds raw runs at the same relative paths in plain Git.
A directory can have files in both places. Some archived runs also serve as local fixtures, for example the
profile noise gate captures. The queue accepts either source without a network request.

## Retrieve one file

The [manifest](../data.tsv) has one tab-separated row per file: path, bytes, SHA-256 and data commit.
From Lowrail's root, set `path` to a row's first field. This downloads only that revision and checks it before use:

```bash
set -euo pipefail
path=docs/bmethod-census.json
read -r bytes sha commit < <(awk -F '\t' -v p="$path" '$1 == p {print $2, $3, $4}' data.tsv)
mkdir -p .amp/in/orb-backup
out=$(mktemp .amp/in/orb-backup/run.XXXXXXXX)
curl -fsSL "https://raw.githubusercontent.com/thomasklemm/lowrail-data/$commit/$path" -o "$out"
test "$(wc -c < "$out")" -eq "$bytes"
printf '%s  %s\n' "$sha" "$out" | sha256sum -c -
```

For a historical replay, copy the verified file into place in a disposable checkout. Don't stage restored data.

## Add a run

Both repositories are public. Use a new path under the topic, with a date or head to distinguish runs.
Keep only the necessary outputs. Check the contents, including nested archives, for environment dumps, credentials,
personal data and local paths. Stop on any finding. Keep each archive below 100 MB and independently readable.

From Lowrail's root, set `path` to the new archive. Use a fresh data checkout and the same commit identity and
hooks as Lowrail. With permission to publish, run:

```bash
set -euo pipefail
path=bench/upstream/TOPIC/RUN.tar.xz
root=$PWD
mkdir -p .amp/in/orb-backup
data=$(mktemp -d "$root/.amp/in/orb-backup/data.XXXXXXXX")
script/check-secrets "$path"
git clone --filter=blob:none --no-checkout https://github.com/thomasklemm/lowrail-data "$data"
git -C "$data" config core.hooksPath "$root/script/hooks"
git -C "$data" read-tree HEAD
test -z "$(git -C "$data" ls-files -- "$path")"
install -D -m 644 "$path" "$data/$path"
(
  cd "$data"
  git add -- "$path"
  git var GIT_AUTHOR_IDENT
  git var GIT_COMMITTER_IDENT
  "$root/script/commit" -m "Keep $path"
  git push origin HEAD:main
)
commit=$(git -C "$data" rev-parse HEAD)
curl -fsSL "https://raw.githubusercontent.com/thomasklemm/lowrail-data/$commit/$path" | cmp "$path" -
printf '%s\t%s\t%s\t%s\n' "$path" "$(wc -c < "$path")" "$(sha256sum < "$path" | cut -d' ' -f1)" "$commit" >> data.tsv
```

If main advanced, start again with a fresh checkout. Never force-push. Commit the manifest row with the summary
in Lowrail. Link to `https://github.com/thomasklemm/lowrail-data/blob/COMMIT/PATH` and use the relative path in
the queue item's `evidence:`. Leave the archive out of the Lowrail commit.
