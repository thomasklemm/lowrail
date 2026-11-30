# frozen_string_literal: true

# Prices request-floor candidates on census workloads: each candidate's inclusive instructions (methods matched by
# its regexp, outermost match only, so nested matches don't count twice) as a share of each workload; mean over
# the label's JIT-flat workloads, reach (workloads >= 0.1%), max.
#   ruby price.rb LABEL_SOURCE [--gets]
# LABEL_SOURCE: a compact census label (*.json.gz, as docs/upstream/data/rails-main-census-14/labels) or a
# script/cpu-census label directory (APP-interpreter.json files). --gets: GET workloads only.
require "json"
require "zlib"

CANDIDATES = {
  "RF1 formats= validates every Mime symbol" => /\AActionView::Template\.validate_formats\z/,
  "RF2 EventReporter#emitting? (structured events gate)" => /\AActiveSupport::EventReporter#emitting\?\z/,
  "RF2b EventReporter#notify" => /\AActiveSupport::EventReporter#notify\z/,
  "RF3 BroadcastLogger#method_missing" => /\AActiveSupport::BroadcastLogger#(method_missing|respond_to_missing\?)\z/,
  "RF4 Request#POST" => /\AActionDispatch::Request#POST\z/,
  "RF4b ParameterFilter#call" => /\AActiveSupport::ParameterFilter#call\z/,
  "RF5 Rails::Rack::Logger#started_request_message" => /\ARails::Rack::Logger#started_request_message\z/,
  "RF6 EventReporter#resolve_payload" => /\AActiveSupport::EventReporter#resolve_payload\z/,
  "RF7 EventReporter::LogSubscriber#log_level_satisfied?" => /\AActiveSupport::EventReporter::LogSubscriber#log_level_satisfied\?\z/,
  "RF8 static FileHandler#attempt" => /\AActionDispatch::FileHandler#attempt\z/,
  "BroadcastLogger log calls (info/debug/add, incl.)" => /\AActiveSupport::BroadcastLogger#(info|debug|warn|add)\z/,
  "Logger::LogDevice#write" => /\ALogger::LogDevice#write\z/,
}.freeze

src, flag = ARGV
workloads =
  if src.end_with?(".gz")
    data = JSON.parse(Zlib::GzipReader.open(src, &:read))
    data["runs"].flat_map do |run|
      run["workloads"].select { _1.fetch("jit_flat", true) }.map do |w|
        [run["app"], w["workload"], w["ir_per_op"], w["methods"].map { |m| m.is_a?(Hash) ? [m["method"], m["incl_ir_per_op"]] : [m[1], m[4]] }]
      end
    end
  else
    Dir["#{src}/*-interpreter.json"].sort.flat_map do |path|
      run = JSON.parse(File.read(path))
      run["workloads"].map { |w| [run["app"], w["workload"], w["ir_per_op"], w["methods"].map { [_1["method"], _1["incl_ir_per_op"]] }] }
    end
  end
workloads.select! { _2.start_with?("GET") } if flag == "--gets"
n = workloads.size
puts "# #{src}: #{n} workloads#{" (GET only)" if flag}; inclusive Ir as % of each workload"
puts
puts "| Candidate | Mean | Reach (≥ 0.1%) | Max |"
puts "| --- | ---: | ---: | --- |"
CANDIDATES.each do |name, re|
  shares = workloads.map do |app, wl, ir, methods|
    # Methods' inclusive costs nest when one matched method calls another; take the largest per workload as a floor.
    incl = methods.select { re.match?(_1[0].to_s) }.map { _2 }.max || 0
    [app, wl, incl / ir]
  end
  mean = shares.sum { _3 } / n
  reach = shares.count { _3 >= 0.001 }
  app, wl, max = shares.max_by { _3 }
  printf("| %s | %.2f%% | %d/%d | %.2f%% (%s %s) |\n", name, 100 * mean, reach, n, 100 * max, app, wl)
end
