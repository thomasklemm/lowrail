#!/usr/bin/env bash
# Reproduces the claims in basecamp/thruster PR 167 ("Strip symbol tables from
# release binaries"): base = origin/main 549ad58, head = PR head 19760cb.
# Usage: GO_SDK=/path/to/go UP=/path/to/thruster-clone OUT=/path/to/out ./commands.sh
# GO_SDK is an unpacked go1.27.4 tarball (sha256 7226736c...4840); UP has refs origin/main and pr167
# (git fetch origin pull/167/head:pr167). Binaries are built under $WORK and are not kept; sizes, hashes and
# command output go to $OUT.
set -uo pipefail
: "${GO_SDK:?}" "${UP:?}" "${OUT:?}"
WORK=${WORK:-$(mktemp -d)}
export PATH="$GO_SDK/bin:$PATH" GOTOOLCHAIN=local GOPATH="$WORK/gopath" GOFLAGS=-modcacherw
BASE=$(git -C "$UP" rev-parse origin/main) HEAD_SHA=$(git -C "$UP" rev-parse pr167)
mkdir -p "$OUT" "$WORK"
exec > >(tee "$OUT/run.log") 2>&1

{
  echo "date: $(date -u +%FT%TZ)"; go version; go env GOOS GOARCH GOTOOLCHAIN
  echo "base: $BASE"; echo "head: $HEAD_SHA"
  lscpu | grep -E 'Model name|^CPU\(s\)'
} | tee "$OUT/env.txt"
git -C "$UP" diff "$BASE" "$HEAD_SHA" | tee "$OUT/diff.patch"

for side in base head; do
  sha=$BASE; [ $side = head ] && sha=$HEAD_SHA
  rm -rf "$WORK/$side"; git -C "$UP" worktree add -f --detach "$WORK/$side" "$sha" >/dev/null
done

echo "== sizes: make dist twice per side, each run with an empty GOCACHE"
printf 'side\trun\tbinary\tbytes\tsha256\tgzip9_bytes\n' > "$OUT/sizes.tsv"
for side in base head; do
  for run in 1 2; do
    ( cd "$WORK/$side" && make clean >/dev/null && GOCACHE="$WORK/gocache-$side-$run" make dist ) || echo "make dist FAILED $side $run"
    for f in "$WORK/$side"/dist/*; do
      printf '%s\t%s\t%s\t%s\t%s\t%s\n' $side $run "$(basename "$f")" "$(stat -c%s "$f")" \
        "$(sha256sum "$f" | cut -d' ' -f1)" "$(gzip -9 -c "$f" | wc -c)" >> "$OUT/sizes.tsv"
    done
    mkdir -p "$WORK/keep/$side-$run" && cp "$WORK/$side"/dist/* "$WORK/keep/$side-$run/"
    rm -rf "$WORK/gocache-$side-$run"
  done
done
column -t -s$'\t' "$OUT/sizes.tsv"

echo "== file(1) and ELF sections, linux-amd64, run 1"
for side in base head; do
  b="$WORK/keep/$side-1/thrust-linux-amd64"
  { file "$b" | sed "s|$WORK/keep/||"; readelf -S -W "$b" | sed -E 's/^ *\[ *[0-9]+\] *//' | awk '{print $1, $2}' | grep -E '^\.(symtab|strtab|gopclntab|go\.buildinfo|note\.go\.buildid|zdebug|debug)' ; } > "$OUT/elf-$side.txt"
  cat "$OUT/elf-$side.txt"
done
for f in "$WORK"/keep/head-1/*; do file "$f" | sed "s|$WORK/keep/||"; done > "$OUT/file-head.txt"; cat "$OUT/file-head.txt"

echo "== size summary (run 1; bytes, MiB = bytes/1048576 as the PR body rounds them, MB = bytes/1e6)"
awk -F'\t' 'NR>1 && $2==1 {b[$3]=($1=="base")?$4:b[$3]; h[$3]=($1=="head")?$4:h[$3]; gb[$3]=($1=="base")?$6:gb[$3]; gh[$3]=($1=="head")?$6:gh[$3]}
  END {print "binary\tbase_bytes\thead_bytes\tchange_pct\tbase_MiB\thead_MiB\tbase_MB\thead_MB\tgzip_change_pct";
    for (n in b) printf "%s\t%d\t%d\t%.2f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\n", n, b[n], h[n], (h[n]-b[n])*100/b[n], b[n]/1048576, h[n]/1048576, b[n]/1e6, h[n]/1e6, (gh[n]-gb[n])*100/gb[n]}' "$OUT/sizes.tsv" | sort | tee "$OUT/sizes-summary.tsv" | column -t -s$'\t'

echo "== go version -m on all four head binaries and base linux-amd64"
for f in "$WORK"/keep/head-1/*; do echo "### head $(basename "$f")"; go version -m "$f"; done > "$OUT/go-version-m-head.txt" 2>&1
echo "### base thrust-linux-amd64" > "$OUT/go-version-m-base.txt"; go version -m "$WORK/keep/base-1/thrust-linux-amd64" >> "$OUT/go-version-m-base.txt" 2>&1
head -12 "$OUT/go-version-m-head.txt"
diff <(sed 1d "$OUT/go-version-m-base.txt") <(go version -m "$WORK/keep/head-1/thrust-linux-amd64" | sed 1d) | tee "$OUT/go-version-m-diff.txt"

echo "== smoke: run the linux-amd64 binary without arguments"
for side in base head; do echo "### $side"; "$WORK/keep/$side-1/thrust-linux-amd64" 2>&1 | head -3; echo "exit=${PIPESTATUS[0]}"; done | tee "$OUT/smoke.txt"

echo "== govulncheck on the built binaries (binary mode; needs network for the vulnerability database)"
( cd "$WORK/head" && for side in base head; do echo "### $side"; go tool govulncheck -mode=binary "$WORK/keep/$side-1/thrust-linux-amd64" 2>&1 | tail -15; done ) | tee "$OUT/govulncheck.txt"


echo "== govulncheck positive control: a program using golang.org/x/net v0.17.0 (http2 server, GO-2023-2102), built with and without -s -w"
mkdir -p "$WORK/vuln" && ( cd "$WORK/vuln" && cat > main.go <<'GO'
package main

import "golang.org/x/net/http2"

func main() {
	s := &http2.Server{}
	s.ServeConn(nil, nil)
}
GO
  printf 'module vuln\n\ngo 1.27.4\n\nrequire golang.org/x/net v0.17.0\n' > go.mod && go mod tidy >/dev/null 2>&1
  go build -trimpath -o v-base . && go build -trimpath -ldflags="-s -w" -o v-head .
  for s in base head; do echo "### $s $(stat -c%s v-$s) bytes"; (cd "$WORK/head" && go tool govulncheck -mode=binary "$WORK/vuln/v-$s" 2>&1 | grep -E '^(Vulnerability|Found|No vulnerabilities|  *Found in|  *Fixed in)|GO-20' ); done ) | tee "$OUT/govulncheck-control.txt"

echo "== panic trace: thrust itself, panic added as the first line of internal.NewConfig, built by make dist"
for side in base head; do
  rm -rf "$WORK/p-$side"; cp -r "$WORK/$side" "$WORK/p-$side"; rm -rf "$WORK/p-$side/dist" "$WORK/p-$side/.git"
  sed -i 's|^func NewConfig() (\*Config, error) {$|&\n\tpanic("probe")|' "$WORK/p-$side/internal/config.go"
  grep -n -A1 '^func NewConfig' "$WORK/p-$side/internal/config.go"
  ( cd "$WORK/p-$side" && make dist >/dev/null ) || echo "panic build FAILED $side"
  "$WORK/p-$side/dist/thrust-linux-amd64" > "$OUT/panic-thrust-$side.txt" 2>&1; echo "exit=$?" >> "$OUT/panic-thrust-$side.txt"
  ls -l "$WORK/p-$side/dist/thrust-linux-amd64" | awk '{print "panic build size " $5}' >> "$OUT/panic-thrust-$side.txt"
  echo "### $side"; head -12 "$OUT/panic-thrust-$side.txt"
done
diff <(grep -v 'panic build size' "$OUT/panic-thrust-base.txt") <(grep -v 'panic build size' "$OUT/panic-thrust-head.txt") && echo "panic traces identical" | tee -a "$OUT/panic-thrust-diff.txt"

echo "== panic trace: the probe program from the PR body, built with the Makefile's flags"
mkdir -p "$WORK/probe" && cat > "$WORK/probe/main.go" <<'GO'
package main

func boom() { panic("probe") }

func main() {
	boom()
}
GO
( cd "$WORK/probe" && printf 'module probe\n\ngo 1.27.4\n' > go.mod
  CGO_ENABLED=0 go build -trimpath -o p-base . && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o p-head . 
  for s in base head; do echo "### $s $(stat -c%s p-$s) bytes"; ./p-$s 2>&1 | head -8; done ) | tee "$OUT/panic-probe.txt"

echo "== make test, base and head"
for side in base head; do
  ( cd "$WORK/$side" && echo "### $side" && go test -count=1 ./... 2>&1 | tail -15 ; echo "make test exit: see below" ) > "$OUT/make-test-gotest-$side.txt"
  ( cd "$WORK/$side" && make test > "$OUT/make-test-$side.txt" 2>&1; echo "exit=$?" >> "$OUT/make-test-$side.txt" )
  tail -4 "$OUT/make-test-$side.txt"
done
echo "== make build unchanged: same diff for bin/"
for side in base head; do ( cd "$WORK/$side" && make build && sha256sum bin/thrust ) ; done | tee "$OUT/make-build.txt"
echo done
