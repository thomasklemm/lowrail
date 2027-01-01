# val-run.sh RUBY...: run the three checks in interpreter, YJIT and ZJIT
D=$(cd $(dirname $0); pwd)
for I in "$@"; do echo "== $($I -v)"
for j in "" "--yjit --yjit-call-threshold=1" "--zjit --zjit-call-threshold=1"; do echo "-- ${j:-interpreter}"
for a in "v20945.rb direct" "v20945.rb send" v20267.rb v20261.rb; do printf '%s: ' "$a"; $I --disable-gems -W0 $j $D/${a% *} ${a#* } 2>&1 | grep -m1 -E '^R|\[BUG\]|Error' | cut -c1-260; done; done; done
