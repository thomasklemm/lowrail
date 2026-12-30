# TRX1: two rich text forms on a page share one hidden input

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 08c635d02a (fork branch `action-text-input-ids-3`), 2026-12-30, Ruby 4.1.0, action_text-trix 2.1.16.

**What breaks:** with the edit forms of two saved records on a page, the second editor shows the first record's content. Typing there changes the
first form, and submitting the second form sends its old content, so the edit is lost. Two forms without a model, such as a new comment under each
post, share an input too.

**Ordinary code that hits it:** `form_with(model: comment) { |f| f.rich_textarea :content }` in a loop or in Turbo frames.

**Cause:** rails/rails 51238 (cb0fd2254a) builds the id from the field's id only. 8.1 used `dom_id(record, ...)`, and a counter without a record.
The pull request doesn't mention the change, and the updated tests render new records only, whose ids didn't change.

**Fix:** `dom_id` again when the field has an id and the object has `to_model`; the counter otherwise. Specs in public apps that look up ids such as
`space_draft_description_trix_input_space_1` match again.

**Differences from 8.1, on purpose:** with `id: nil`, two attributes of one record share an input on 8.1. Main fixed that and it stays fixed. A plain
object without `to_model` raises on 8.1 and renders on main; that stays too. A hand-written model with `to_key` and `model_name` but no `to_model`
gets the counter.

**Not fixed, as on 8.1:** two forms for new records of one class, or two for the same record, still share an id. The counter restarts in every process,
so forms without a model that come from two processes can still collide.

**Reviews:** Astra rejected aecdc3e1d4 (`id: nil`) and c4ddf9bdcb (decorators that only have `to_model`). Both approve 08c635d02a. Neon is out: Gemini allowance used up.

[browser.sh](browser.sh) with [page.rb](page.rb), [ids.rb](ids.rb) and their [outputs](runs).
