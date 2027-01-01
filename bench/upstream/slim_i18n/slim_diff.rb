# frozen_string_literal: true

# slim_diff.rb BASE.txt SLIM.txt: probe.rb's differences between i18n and slim-i18n by kind, with one example each.
# Both outputs come from probe.rb with SKIP_TEXTS=utf16 (a UTF-16 text makes slim-i18n raise for its whole locale).
base, slim = ARGV.map { |f| File.readlines(f, encoding: "BINARY", chomp: true) }
gone = slim.grep(/\AK /).map { _1[/\AK (.*) not/, 1] }
base = base.reject { |l| gone.any? { |g| l.match?(/\A[TBFL] #{Regexp.escape(g)} :?"?\w/) } }
slim = slim.grep_v(/\AK /)
abort "not aligned: #{base.size} / #{slim.size}" unless base.size == slim.size
thaw = ->(l) { l.gsub(":frozen", "").gsub("Concurrent::Hash", "Hash") }
kinds = Hash.new { |h, k| h[k] = [] }
base.zip(slim) do |x, y|
  next if x == y
  kind = if thaw.(x) == thaw.(y) then "only frozenness or the Hash class"
         elsif x.include?("InvalidPluralizationData") then "count: without the plural form (i18n PR 769, in slim-i18n)"
         elsif x.match?(/\A[TBF] [^{]*? nil Hash\{/) then "nil key (i18n PR 770, in slim-i18n)"
         elsif x.match?(/\A[TBF]/) && x.include?(":resolve=>false") then "resolve: false with a default"
         elsif x.start_with?("F") && x.include?("FrozenError") then "a frozen options Hash given to the backend (i18n raises)"
         elsif x.start_with?("B") && [x, y].map { thaw.(_1)[/\A.*?\} => Array\[(.*), Hash/, 1] }.uniq.one? then "the caller's options Hash afterwards (i18n shortens default:)"
         elsif x.start_with?("L") then "localize (i18n PR 768, in slim-i18n)"
         else { "C" => "changes at run time", "I" => "interpolation patterns", "S" => "locale and configuration" }.fetch(x[0], "translate") end
  kinds[kind] << [x, y]
end
puts "#{base.size} observations, #{kinds.values.sum(&:size)} differ"
kinds.sort_by { |_, v| -v.size }.each { |k, v| puts "#{v.size}  #{k}"; v.first(Integer(ENV.fetch("N", 1))).each { |x, y| puts "    i18n: #{x[0, 260]}", "    slim: #{y[0, 260]}" } }
