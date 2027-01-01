# encoding: utf-8
# digest of formatted backtraces over file names, line numbers and method names
out = []
names = ["short.rb", "a" * 140 + ".rb", "é長.rb", "長.rb".encode("Windows-31J"), "\xff\xfe.rb".b, "bad\xff.rb", "x.rb".encode("UTF-16LE")]
names.each do |f|
  [0, -3, 7, 2_147_483_600].each do |l|
    ["foo", "鶴"].each do |n|
      k = Class.new
      r = begin
        k.class_eval("def #{n}(w) = w ? raise('x') : [caller(0, 1).first, caller_locations(0, 1).first.to_s]", f, l)
        a = k.new.send(n, false)
        b = begin; k.new.send(n, true); rescue RuntimeError; $!.backtrace.first; end
        [*a, b].map { |s| [s.b, s.encoding.to_s, s.valid_encoding?, s.ascii_only?] }
      rescue => e
        [e.class.name, e.message.b]
      end
      out << [f.encoding.to_s, r]
    end
  end
end
utf16, rest = out.partition { _1[0] == "UTF-16LE" }
require "digest"
puts "R #{rest.size} cases, #{rest.count { |_, r| r[0].is_a?(String) }} raise, sha #{Digest::SHA256.hexdigest(Marshal.dump(rest))[0, 16]}; UTF-16LE raise #{utf16.count { |_, r| r[0].is_a?(String) }}/#{utf16.size}"
