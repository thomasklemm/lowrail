# ruby predict.rb COUNT_DIR : expected Ir saving per iteration without a JIT = protected sends per iteration (count.sh)
# x PCC1's per-call saving for that method kind on a single caller class (../interp/a3a8cd32b5.tsv, master -> PCC1):
# cfunc (Hash#[] alias) 499 -> 327, iseq 457 -> 228, attr_reader 378 -> 174, attr_writer 490 -> 243.
# Callers of many classes on one cache save less (three rotating callers 791 -> 711), so this is an upper bound.
require "json"
SAVING = { 0 => 457 - 228, 1 => 499 - 327, 2 => 490 - 243, 3 => 378 - 174 } # VM_METHOD_TYPE_ISEQ, CFUNC, ATTRSET, IVAR
Dir[File.join(ARGV[0], "*.json")].sort.each do |f|
  j = JSON.parse(File.read(f))
  next if j["per_itr"] < 1000
  ir = j["sites"].sum { (_1["ok"] + _1["denied"]) * SAVING.fetch(_1["def_type"], 0) } / j["itrs"].to_f
  printf("%-15s %8.0f sends/itr  expected saving %6.2fM Ir/itr\n", File.basename(f, ".json"), j["per_itr"], ir / 1e6)
end
