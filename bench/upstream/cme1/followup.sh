#!/usr/bin/env bash
# followup.sh RUBY [REPS]: the review follow-up probes (eql?, direct attr hook, refinements) under interpreter, YJIT and ZJIT
ruby=$1; reps=${2:-1}; dir=$(dirname "$0")
cells=(
  "eql_call.rb" "eql_lookup_true.rb" "eql_req.rb" "eql_prepend.rb" "hook_direct_attr.rb" "hook_chilled.rb"
  "refine_warn.rb" "refine_to_hash.rb" "refine_more.rb"
)
for jit in "" "--yjit --yjit-call-threshold=1" "--zjit --zjit-call-threshold=1"; do
  for c in "${cells[@]}"; do
    set -- $c; f=$1; shift
    res=()
    for ((i = 0; i < reps; i++)); do
      out=$(timeout 120 "$ruby" --disable-gems $jit "$dir/$f" "$@" 2>&1); st=$?
      if grep -q "Assertion Failed" <<<"$out"; then res+=("ASSERT@$(grep -m1 -oE '\((vm_call[a-z_0-9]+|vm_callee_setup_arg|def_iseq_ptr)' <<<"$out" | tr -d '(')")
      elif grep -q "Segmentation\|\[BUG\]" <<<"$out"; then res+=("CRASH@$(grep -m1 -oE '\((vm_call[a-z_0-9]+|vm_callee_setup_arg|def_iseq_ptr)' <<<"$out" | tr -d '(')")
      elif [ $st -ne 0 ]; then res+=("exit$st:$(grep -m1 -oE '\(([A-Z][A-Za-z]+Error)\)' <<<"$out" | tr -d '()')")
      else last=$(tail -n1 <<<"$out"); res+=("${last:-ok}"); fi
    done
    printf '%-6s %-32s %s\n' "${jit%% *}" "$f $*" "$(printf '%s\n' "${res[@]}" | sort | uniq -c | tr -s ' \n' ' ')"
  done
done
