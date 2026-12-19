# frozen_string_literal: true

# Census 14 work clusters and held-item paths: self instructions of the methods
# that do one piece of work, as a share of each whole workload (cpu_harness
# method self cost). Mean over the JIT-flat workloads, reach (>= 0.1%), max,
# score = mean x reach / n. Census 12's clusters plus the held queue items' paths.
#   ruby clusters.rb DIR LABEL MODE [--tsv]
#   ruby clusters.rb --avoidable CPU.json.gz ALLOC_DIR RAILS_GIT_DIR [TWIN.json.gz]
require "json"

if ARGV.first == "--avoidable"
  require_relative "budgets"
  CensusBudgets.report(ARGV.fetch(1), ARGV.fetch(2), ARGV.fetch(3), aa: ARGV[4])
  exit
end

CLUSTERS = {
  "query cache key hashing" => /QueryCache::Store#compute_if_absent|QueryCache::Store#\[\]|QueryCache::Store::Key|Relation::QueryAttribute#hash|ActiveModel::Attribute#hash|ActiveModel::Type::Value#hash/,
  "IsolatedExecutionState reads" => /IsolatedExecutionState\.(\[\]|context)\z/,
  "AR connection lookup" => /ConnectionHandling#(connection_specification_name|connection_pool)|ActiveRecord::Base\.(connected_to_stack|current_role|current_shard|connection_handler|current_preventing_writes)|ConnectionHandler#retrieve_connection_pool|ConnectionPool::LeaseRegistry#lease|WeakKeyMap#\[\]/,
  "InheritableOptions parent reads (OO1)" => /InheritableOptions#initialize|OrderedOptions#(\[\]|method_missing|_get)\z/,
  "filtered parameters" => /ActiveSupport::ParameterFilter#/,
  "notifications fan-out" => /Notifications::(Fanout|FanoutIteration|Instrumenter|Fanout::Handle|Fanout::BaseGroup)/,
  "CSRF token masking" => /RequestForgeryProtection#(csrf_token_hmac|xor_byte_strings|mask_token|per_form_csrf_token|global_csrf_token|real_csrf_token|unmask_token|compare_with_real_token)/,
  "tag attribute building (TO1)" => /TagBuilder#(tag_options|append_tag_option|tag_option|boolean_tag_option)|ERB::Util\.xml_name_escape|ERBUtil#html_escape/,
  "tag escaping super (TE1)" => /ERB::Util\.(unwrapped_html_escape|html_escape)\z|ERBUtil#(unwrapped_html_escape|html_escape)\z/,
  "env_config merge (build_request)" => /Rails::(Engine|Application)#build_request/,
  "inertia_rails config (Hash#extract!)" => /Hash#extract!/,
  "cache_quoted_name" => /Quoting::ClassMethods#cache_quoted_name/,
  "form builder Tags (FH2)" => /Helpers::Tags::(Base|Placeholderable|Translator|TextField|TextArea|RadioButton|CheckBox|Label)#/,
  "label translation (LBL1)" => /Helpers::Tags::(Translator|Label)#|I18n::Backend|I18n\.(translate|t|exists\?)/,
  "dirty tracking (DT1)" => /AttributeMutationTracker#|ActiveModel::Dirty#|AttributeSet#(forget|map|each_value|keys)|ActiveRecord::AttributeMethods::Dirty#/,
  "TimeWithZone/TZInfo (TWZ1)" => /TimeWithZone#|TZInfo::|ActiveSupport::TimeZone#(period_for|periods_for|utc_to_local|local_to_utc)/,
  "MessageEncryptor (MK1)" => /MessageEncryptor(\.|#)/,
  "Object#try (CB1, PI3)" => /(Object|NilClass|Delegator)#try!?\z/,
  "debug view (DV1)" => /DebugView#|ExceptionWrapper#/,
  "Hash#symbolize_keys! (cookie jar writes)" => /Hash#symbolize_keys!\z/,
  "Arel collectors (Composite, PlainString, Bind)" => /Arel::Collectors::/,
  "I18n gem (all callers)" => /\AI18n[.:]/,
}.freeze

# Inclusive cost of entry points whose work sits mostly in gems (I18n).
INCLUSIVE = {
  "validation messages (Error.generate_message, incl.)" => /\AActiveModel::Error\.generate_message\z/,
}.freeze

return unless $PROGRAM_NAME == __FILE__

dir, label, mode, fmt = ARGV
workloads = Dir["#{dir}/#{label}/*-#{mode}.json"].sort.flat_map do |path|
  run = JSON.parse(File.read(path))
  run["workloads"].select { _1.fetch("jit_flat", true) }.map { [run["app"], _1] }
end
n = workloads.size
puts "# #{label} #{mode}: #{n} workloads; cluster self Ir as % of each workload" unless fmt
CLUSTERS.merge(INCLUSIVE).each do |name, re|
  field = INCLUSIVE.key?(name) ? "incl_ir_per_op" : "self_ir_per_op"
  shares = workloads.map do |app, w|
    [app, w["workload"], w["methods"].select { re.match?(_1["method"]) }.sum { _1[field] } / w["ir_per_op"]]
  end
  mean = shares.sum { _3 } / n
  reach = shares.count { _3 >= 0.001 }
  app, wl, max = shares.max_by { _3 }
  apps = shares.select { _3 >= 0.001 }.map(&:first).uniq.size
  if fmt
    puts [name, (100 * mean).round(3), reach, n, apps, shares.count { _3 >= 0.01 }, (100 * max).round(3), "#{app} #{wl}", (100 * mean * reach / n).round(3)].join("\t")
  else
    printf("%-40s mean %6.3f%%  reach %2d/%d (%d apps)  >=1%%: %2d  max %6.3f%% %s %s  score %.3f\n", name, 100 * mean, reach, n, apps,
      shares.count { _3 >= 0.01 }, 100 * max, app, wl, 100 * mean * reach / n)
  end
end
