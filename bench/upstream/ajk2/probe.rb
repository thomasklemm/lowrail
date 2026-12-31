# Differential probe: RAILS_DIR's Active Job, argument shapes a caller can hand to serialize.
%w[activesupport activejob].each { $:.unshift "#{ENV.fetch("RAILS_DIR")}/#{_1}/lib" }
require "active_support/all"; require "active_job"; require "json"
ActiveJob::Base.logger = nil; ActiveJob::Base.queue_adapter = :inline
A = ActiveJob::Arguments
class K; class << self; ruby2_keywords def c(*a) = a; end; end
R = ->(*a, **k) { "pos=#{a.inspect} kw=#{k.inspect}" }
def t(name) = puts("#{name}: #{begin; yield; rescue => e; "#{e.class}: #{e.message[0, 90]}"; end}")
cases = { flagged: K.c(1, a: 2), plain: K.c(1, { a: 2 }), str: K.c(1, "a" => 2), mixed: K.c("a" => 1, b: 2), empty: K.c(1),
  nested: [K.c(1, a: { b: 3 })], hwia: K.c(ActiveSupport::HashWithIndifferentAccess.new(a: 1)), flagged_mid: [K.c(a: 1).last, 5], manual: [Hash.ruby2_keywords_hash({ z: 1 })] }
cases.each do |n, args|
  t("#{n} json") { JSON.generate(A.serialize(args)) }
  t("#{n} back") { d = A.deserialize(JSON.parse(JSON.generate(A.serialize(args)))); n == :nested ? R.call(*d[0]) : R.call(*d) }
end
class J < ActiveJob::Base; def perform(*a, **k) = $r = R.call(*a, **k); end
t("assigned") { j = J.new; j.arguments = K.c(1, a: 2); ActiveJob::Base.execute(JSON.parse(JSON.generate(j.serialize))); $r }
t("assigned now") { j = J.new; j.arguments = K.c(1, a: 2); j.perform_now; $r }
t("later") { J.perform_later(1, a: 2); $r }
t("later pos") { J.perform_later(1, { a: 2 }); $r }
t("nested job arg") { J.perform_later(K.c(1, a: 2)); $r }
