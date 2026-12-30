# String-in, string-out pruning without decorators against today's path. Prints µs per call and objects per call; "again" is the A/A.
require "loofah"; require "objspace"
C = "<p>Thanks, that fixed it. I had to run <code>bin/setup</code> twice, see <a href=\"https://example.com/issues/12\">the issue</a>.</p>\n<ul><li>Ruby 4.1</li><li>Rails 8.1</li></ul>\n<p>Is there a <strong>release</strong> planned?<br>I can test it.</p>\n"
def now(h) = Loofah.html5_fragment(h).scrub!(:prune).to_s
def again(h) = Loofah.html5_fragment(h).scrub!(:prune).to_s
def string(h)
  doc = Nokogiri::HTML5::Document.new; doc.encoding = h.encoding.name
  f = Loofah::HTML5::DocumentFragment.new(doc, h); s = Loofah::Scrubbers::Prune.new
  f.children.each { |n| s.traverse(n) }; f.to_s
end
raise "differs" unless now(C) == string(C)
M = %i[now again string]
t = M.to_h { [_1, []] }
clock = -> { Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) }
M.each { |m| 3000.times { send(m, C) } }
25.times { |i| M.rotate(i).each { |m| GC.start; GC.disable; a = clock.(); 300.times { send(m, C) }; t[m] << (clock.() - a) / 300 * 1e6; GC.enable } }
M.each { |m| GC.disable; a = GC.stat(:total_allocated_objects); 100.times { send(m, C) }; n = (GC.stat(:total_allocated_objects) - a) / 100; GC.enable; puts "%-7s median %.0f µs  objects %d" % [m, t[m].sort[12], n] }
