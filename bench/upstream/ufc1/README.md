# UFC1: Active Storage rejects files that no longer have a path

Rails main 8fee28d687, 8-1-stable 7cde816f02, fix 0f1d57bbc7 (fork branch `checksum-unlinked-file`), 2026-12-30, Ruby 4.1.0, Puma 8.0.1.

**What breaks:** `ActiveStorage::Blob.create_and_upload!(io: request.body, filename: "a")` raises `Errno::ENOENT` once the body is too large for
Puma to keep in memory. Any `File` that was unlinked or renamed after opening fails the same way, through `create_and_upload!` and `attach`.

**Ordinary code that hits it:** an API endpoint that stores a raw upload with `attach(io: request.body, filename: ...)`. Small bodies are a
`StringIO` and work, so tests with small files pass. editor-api (Raspberry Pi), SciNote and rails-dictaphone have this code (read, not run).

**8.1 and neighbours:** 8.1 stores these files. On main, a `StringIO` and an unlinked `Tempfile` still work; only `File` fails.

**Cause:** rails/rails 54468 (d1e31dd4f9) computes the checksum of a `File` with `Digest.file`, which opens its path again.

**Fix:** read the given file, from its start, as opening the path did. Two cases now also work that fail on main or 8.1: a `File` with unflushed
writes, and services with a chunk size of 0 (the io is rewound after reading).

**Rejected version:** 5be2bf42d9 left the io at its end when the chunk size is 0, and its test didn't cover the rewind (Astra and Opus).

**Known limit, accepted:** a service that overrides the private chunk size to 0 and gets a `File` opened with transcoding hashes the converted text.

**Reviews:** Astra and Opus approve 0f1d57bbc7. Neon is out: Gemini allowance used up.

[storage.rb](storage.rb) and [puma.rb](puma.rb) with their [outputs](runs). The full Active Storage suite has the same 36 failing tests on main and
with the fix; this orb has no Poppler or yarn. Not run: live S3 or GCS, Windows, other Ruby versions.
