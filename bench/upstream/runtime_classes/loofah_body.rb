require "loofah"

comment = <<~HTML
  <p>Thanks, that fixed it. I had to run <code>bin/setup</code> twice, see <a href="https://example.com/issues/12">the issue</a>.</p>
  <ul><li>Ruby 4.1</li><li>Rails 8.1</li></ul>
  <p>Is there a <strong>release</strong> planned?<br>I can test it.</p>
HTML

UpstreamBench.report("scrub a comment") { Loofah.html5_fragment(comment).scrub!(:prune).to_s }
UpstreamBench.report("scrub one line") { Loofah.html5_fragment("Thanks, that <b>fixed</b> it").scrub!(:prune).to_s }
UpstreamBench.report("text of a comment") { Loofah.html5_fragment(comment).text }
