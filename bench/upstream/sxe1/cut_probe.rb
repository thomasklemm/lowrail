src = "class Prices\n  LABELS = [\"#{"日" * 60}\", format(, \"#{"日" * 60}\"]\nend\n"
begin; eval(src, nil, "prices.rb"); rescue SyntaxError => e; puts "#{RUBY_VERSION}: source valid=#{src.valid_encoding?} message valid=#{e.message.valid_encoding?}"; end
