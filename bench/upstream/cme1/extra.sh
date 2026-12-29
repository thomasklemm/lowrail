#!/usr/bin/env bash
# extra.sh RUBY [REPS]: the review's 21 extra cases plus the on-stack probe, under interpreter, YJIT and ZJIT
ruby=$1; reps=${2:-1}; dir=$(dirname "$0")
cells=()
for k in rest post kwrest blk; do cells+=("rest_warn.rb $k"); done
for k in reader writer aref aset; do for v in c ruby; do cells+=("hook_remove.rb $k $v"); done; done
for k in send protected super alias splatkw fwd bmethod arity both; do cells+=("more.rb $k"); done
for v in send __send__ method_call; do for t in cfunc aset rest; do cells+=("onstack.rb $v $t"); done; done
for jit in "" "--yjit --yjit-call-threshold=1" "--zjit --zjit-call-threshold=1"; do
  for c in "${cells[@]}"; do
    set -- $c; f=$1; shift; res=()
    for ((i = 0; i < reps; i++)); do
      out=$(timeout 180 "$ruby" --disable-gems $jit "$dir/$f" "$@" 2>&1); st=$?
      if grep -q "Assertion Failed" <<<"$out"; then res+=("ASSERT@$(grep -m1 -oE '\((vm_[a-z_0-9]+|setup_parameters_complex|rb_[a-z_0-9]+)\+' <<<"$out" | tr -d '(+')")
      elif grep -q "Segmentation\|\[BUG\]" <<<"$out"; then res+=("CRASH")
      elif [ $st -ne 0 ]; then res+=("exit$st:$(grep -m1 -oE '\(([A-Z][A-Za-z]+Error)\)' <<<"$out" | tr -d '()')")
      else last=$(tail -n1 <<<"$out"); res+=("${last:-ok}"); fi
    done
    printf '%-6s %-28s %s\n' "${jit%% *}" "$f $*" "$(printf '%s\n' "${res[@]}" | sort | uniq -c | tr -s ' \n' ' ' | cut -c1-110)"
  done
done
