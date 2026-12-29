#!/usr/bin/env bash
# matrix.sh RUBY [REPS]: every repro in this directory under interpreter, YJIT and ZJIT; one line per cell
ruby=$1; reps=${2:-1}; dir=$(dirname "$0")
cells=(
  "probe.rb iseq warn leaf" "probe.rb iseq warn sub" "probe.rb iseq hash leaf" "probe.rb iseq hash sub"
  "probe.rb iseq_opt warn leaf" "probe.rb iseq_opt hash sub" "probe.rb tail warn leaf" "probe.rb tail hash sub"
  "cfunc2.rb leaf" "cfunc2.rb sub" "probe.rb bmethod_sym hash leaf" "probe.rb attrset hash leaf"
  "attr.rb ivar" "attr.rb ivar_trace" "attr.rb struct_aref" "attr.rb struct_aset" "trace_attr.rb" "mini.rb" "regress.rb"
)
for jit in "" "--yjit --yjit-call-threshold=1" "--zjit --zjit-call-threshold=1"; do
  for c in "${cells[@]}"; do
    set -- $c; f=$1; shift
    res=()
    for ((i = 0; i < reps; i++)); do
      out=$(timeout 120 "$ruby" --disable-gems $jit "$dir/$f" "$@" 2>&1); st=$?
      if grep -q "Assertion Failed" <<<"$out"; then res+=("ASSERT@$(grep -m1 -oE '\((vm_call[a-z_0-9]+|vm_callee_setup_arg)' <<<"$out" | tr -d '(')")
      elif grep -q "Segmentation\|\[BUG\]" <<<"$out"; then res+=("CRASH@$(grep -m1 -oE '\((vm_call[a-z_0-9]+|vm_callee_setup_arg)' <<<"$out" | tr -d '(')")
      elif [ $st -ne 0 ]; then res+=("exit$st:$(grep -m1 -oE '\(([A-Z][A-Za-z]+Error)\)' <<<"$out" | tr -d '()')")
      else last=$(tail -n1 <<<"$out"); res+=("${last:-ok}"); fi
    done
    printf '%-6s %-32s %s\n' "${jit%% *}" "$f $*" "$(printf '%s\n' "${res[@]}" | sort | uniq -c | tr -s ' \n' ' ')"
  done
done
