# SLI1: attachment partials with strict locals raise in the editor

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix c77ba67184 (fork branch `action-text-in-editor-strict-locals-2`), 2026-12-30, Ruby 4.1.0.

**What breaks:** `form.rich_textarea :content` raises `unknown local: :in_editor` when the content has an attachment whose editor partial has strict
locals and doesn't declare `in_editor`.

**Ordinary code that hits it:** `<%# locals: (image:, in_gallery: false) -%>`. better-together-org/community-engine-rails has this in
`_image_trix.html.erb` and `_video_block_trix.html.erb`; read, not run.

**Cause:** rails/rails 58511 (aaefe1591b) passes `in_editor: true` to all of them. The local is in neither the CHANGELOG nor a test.

**Fix:** pass it as an implicit local, the mechanism Action View has for `_counter` and `_iteration` (rails/rails 49780). Partials that declare
`in_editor`, take `**` or have no strict locals still get it. Objects per partial render are unchanged: 27 and 28.

**Side effect:** `implicit_locals:` becomes a working, undocumented option of `render partial:`. The test for the raise doesn't cover that `in_editor`
still arrives where it is declared; both reviewers checked that by hand.

**Not a regression:** a partial that doesn't declare `in_gallery` raises on the page, on 8.1 and main.

**Reviews:** Astra and Opus approve c77ba67184. d2eccabc43 allocated an array per partial and was replaced before review. Neon is out: Gemini allowance used up.

[strict.rb](strict.rb), [alloc.rb](alloc.rb) and their [outputs](runs).
