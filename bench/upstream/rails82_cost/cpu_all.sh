#!/usr/bin/env bash
# cpu_all.sh OUT WORKERS [APP...]  Instruction runs for every app, YJIT first, then the interpreter
# (40 warmup calls). Needs about 2.5 GB per worker.
here=$(cd "$(dirname "$0")" && pwd); out=$1 workers=$2; shift 2
apps=("$@"); if ((!$#)); then apps=(blog writebook casa pingcrm redprints-cfp react-starter-kit hackatime rubygems); fi
for phase in yjit interp; do for app in "${apps[@]}"; do echo "$app $phase"; done; done |
  xargs -P "$workers" -L1 bash -c 'bash "$0/run.sh" "$1" "$2" "$3" > "/tmp/cpu-$2-$3.log" 2>&1' "$here" "$out"
echo "CPU DONE"
