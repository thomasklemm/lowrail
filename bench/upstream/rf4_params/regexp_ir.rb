# RF4b: Callgrind instructions per Regexp#match? for the generated filter_parameters list, compiled the way
# ParameterFilter does it (precompile_filters' union of /i literals, and the single /i alternation), against
# controls that isolate Onigmo's share: the same alternation without /i, a prefix-factored /i alternation, the /i
# alternation without the six literals that contain s or k, and one /i literal.
#   valgrind --tool=callgrind --toggle-collect=rb_ary_cycle ruby regexp_ir.rb CASE KEY N   (and N = 0)
F = %w[passw email secret token _key crypt salt certificate otp ssn cvv cvc].freeze
CASES = {
  "precompiled union" => Regexp.union(F.map { Regexp.new(Regexp.escape(_1), true) }),
  "one /i alternation" => Regexp.new(F.join("|"), true),
  "no /i" => Regexp.new(F.join("|")),
  "factored /i" => /c(?:rypt|ertificate|v[vc])|s(?:ecret|alt|sn)|passw|email|token|_key|otp/i,
  "/i without s,k literals" => Regexp.new((F - %w[passw secret token _key salt ssn]).join("|"), true),
  "single /i literal" => /email/i,
}.freeze
name, key, n = ARGV
re = CASES.fetch(name)
key = key.dup.freeze
3000.times { re.match?(key) }
[re].cycle(Integer(n)) { |r| r.match?(key) }
