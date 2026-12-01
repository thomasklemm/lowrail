# ruby saving.rb CG_DIR COUNT_DIR : Ir saved per iteration (base - PCC1, ± the 95% half-width of summary.rb cg), per
# protected send (count.sh), and the interpreter prediction (predict.rb).
require "json"
cg, count = ARGV
sends = Dir[File.join(count, "*.json")].to_h { [File.basename(_1, ".json"), JSON.parse(File.read(_1))["per_itr"]] }
pred = `#{RbConfig.ruby} #{File.join(__dir__, "predict.rb")} #{count}`.lines.to_h { a = _1.split; [a[0], a[5].to_f] }
JSON.parse(`#{RbConfig.ruby} #{File.join(__dir__, "summary.rb")} cg #{cg}`).each do |r|
  s = r["base"] - r["pcc1"]
  h = (r["ci"][1] - r["ci"][0]) / 2 * r["base"]
  printf("%-14s %-6s saved %6.2fM ± %4.2fM Ir/itr = %4.0f Ir per protected send%s\n", r["bench"], r["mode"], s / 1e6,
         h / 1e6, s / sends.fetch(r["bench"]), r["mode"] == "interp" ? format(" (predicted %.2fM)", pred[r["bench"]]) : "")
end
