Reply to kares, posted 2026-12-14 13:09 UTC as https://github.com/rails/rails/pull/59611#issuecomment-7699969002 (Astra approved the exact text, Thomas approved posting):

Moving Railties’ `prism` dependency to the generated Gemfile wouldn’t avoid installing it on JRuby. On Rails main, Railties depends on Action Pack, which depends on Action View. Action View added its own `prism` dependency in #59919.

Action View requires `prism` at boot when Rails eager loads it in production. With the 8.1 defaults, it uses `prism` to find `render` calls in compiled ERB for cache digests. It also checks strict locals containing `&` for a block parameter with `prism`.

Railties uses `prism` for test line filtering and source annotations. Ruby 4.1 will ship `prism` as a bundled gem, so under Bundler `require "prism"` needs it in the active bundle. Changing the generator wouldn’t update existing Gemfiles.
