# TCB1: a tag builder with content and a block escapes the block's HTML

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 96ec30eaa9 (fork branch `tag-builder-content-and-block-2`), 2026-12-30, Ruby 4.1.0.

**What breaks:** `tag.p("Hello ") { tag.b("World") }` prints the block's HTML as text. A `nil` block after plain String content, and an
Integer as content, raise `TypeError`. 8.1 dropped the content and rendered the block.

**Cause:** rails/rails 56293 (3c3f6c8a25) renders both, on purpose, with `content += capture(...)`. With plain String content, `+` gives a plain
String, which is then escaped as a whole. That PR's example and test use only plain text; nobody discussed escaping.

**Fix:** escape the content on its own, then append the block. The result still shows both.

**Rejected version:** b3cbf8012a joined with interpolation and marked the result safe. Astra and Opus showed that an unsafe `SafeBuffer`
returned by the block then became raw HTML. The first test also couldn't tell escaped content from unescaped (Opus).

**Reviews:** Astra (286 combinations) and Opus approve 96ec30eaa9. Neon is out: Gemini allowance used up.

**Who hits it:** no app confirmed. On 8.1 the content was dropped, so existing code has little reason to pass both; new 8.2 code does.

[tag.rb](tag.rb) and its [outputs](runs). The full Action View suite passes: 3,033 runs, 0 failures.
