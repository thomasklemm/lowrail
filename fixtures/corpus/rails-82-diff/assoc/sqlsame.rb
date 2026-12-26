# sqlsame.rb CMP.txt A.sql B.sql: for each CONTENT/ORDER case in a cmp.rb report, whether both sides sent the same SQL.
names = File.read(ARGV[0])[/## CONTENT\n(.*?)(?=\n## |\z)/m, 1].to_s.lines.grep_v(/^  /).map(&:chomp) +
        File.read(ARGV[0])[/## ORDER\n(.*?)(?=\n## |\z)/m, 1].to_s.lines.grep_v(/^  /).map(&:chomp)
sql = ->(f) { File.foreach(f).to_h { |l| n, s = l.chomp.split("\t", 2); [n, s] } }
a, b = sql.(ARGV[1]), sql.(ARGV[2])
same, diff = names.partition { |n| a[n] == b[n] }
puts "same SQL: #{same.size}, different SQL: #{diff.size}"
puts diff.map { |n| "  D #{n}" }, same.map { |n| "  S #{n}" } if ENV["V"]
