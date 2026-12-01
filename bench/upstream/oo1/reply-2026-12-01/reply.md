Thanks! Agreed on the name, I've added `# :nodoc:` to the alias (api.rubyonrails.org lists `_get` today).

Yes, it's a whole Writebook request for a book page, measured after warm-up with the logging a new app generates. Each request runs 8 SQLite queries (account, session, user, the book joined with its accesses, Active Storage attachments, leaves, sections and accesses) plus 3 query cache hits, and reads one cached fragment from Redis. SQLite runs in the Ruby process, so the 0.3% is of everything the request does, the queries included.

The gain per request is small, but it comes from a one-line change, and `protected` doesn't guard much here: `_get` is an alias of `Hash#[]`, which is public anyway. It applies to every request that reads controller or view config, mostly the CSRF settings, `asset_host` and `relative_url_root`. With ZJIT it is 0.6% on the same page.
