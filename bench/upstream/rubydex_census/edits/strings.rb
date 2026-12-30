arg = ARGV.dup; load File.join(__dir__, "edits.rb")
{ "alias_method, file deleted" => [{ "a.rb" => ["class K; def self.s; end; end"], "b.rb" => ["class K; class << self; alias_method :v, :s; end; end"] }, [["b.rb", nil]]],
  "module_function, file deleted" => [{ "a.rb" => ["module M; def self.f; end; end"], "b.rb" => ["module M; class << self; end; module_function; def f; end; end"] }, [["b.rb", nil]]],
  "module_function, two files" => [{ "a.rb" => ["module M; module_function; def f; end; end"], "b.rb" => ["module M; class << self; end; module_function; def f; end; end"] }, [["b.rb", nil]]],
}.each { |k, (i, s)| r = guarded(i, s, last_only: true); puts "#{k.ljust(34)} #{r ? "DIFF #{r[1].first.inspect[0, 150]}" : "same"}" }
