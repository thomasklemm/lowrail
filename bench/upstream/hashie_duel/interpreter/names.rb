# frozen_string_literal: true
# Runs duel 0.3.1's own Comment#reports and Comment#body on report directories named as the artifacts would be.
# Usage: ruby hd4-names.rb GEM_LIB NAME...
require 'tmpdir'
require 'fileutils'
lib = ARGV.shift
$LOAD_PATH.unshift(lib)
require 'json'
require 'duel/comment'
comment = Duel::Comment.allocate
comment.instance_variable_set(:@env, {})
Dir.mktmpdir do |dir|
  ARGV.shuffle(random: Random.new(3)).each do |name|
    report = File.join(dir, name.empty? ? 'duel-report' : "duel-report-#{name}")
    FileUtils.mkdir_p(report)
    File.write(File.join(report, 'duel.md'), "report of #{name}\n")
    File.write(File.join(report, 'comment.env'), "pr=1\ncomment=change\nstatus=passed\n")
  end
  reports = comment.send(:reports, dir)
  puts "order: #{reports.map { |r| File.basename(r) }.inspect}"
  puts comment.send(:body, reports)
  puts "status: #{%w[pr comment status].map { |n| comment.send(:merged, n, reports.map { |r| comment.send(:said, n, r) }) }.inspect}"
end
