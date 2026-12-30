require "loofah"
require "rails-html-sanitizer"

comment = <<~HTML
  <p>Thanks, that fixed it. I had to run <code>bin/setup</code> twice, see <a href="https://example.com/issues/12">the issue</a>.</p>
  <ul><li>Ruby 4.1</li><li>Rails 8.1</li></ul>
  <p>Is there a <strong>release</strong> planned?<br>I can test it.</p>
HTML
safe = Rails::HTML5::SafeListSanitizer.new
full = Rails::HTML5::FullSanitizer.new
subclass = Class.new(Rails::HTML::PermitScrubber)

UpstreamBench.report("sanitize a comment") { safe.sanitize(comment) }
UpstreamBench.report("sanitize one line") { safe.sanitize("Thanks, that <b>fixed</b> it") }
UpstreamBench.report("strip_tags on a comment") { full.sanitize(comment) }
UpstreamBench.report("plain text") { safe.sanitize("Thanks, that fixed it") }
UpstreamBench.report("custom scrubber, a comment") { safe.sanitize(comment, scrubber: subclass.new) }
