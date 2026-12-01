# Default Accept headers (2026-12-01)

echo.js logged the Accept header of one request per client, sent with no Accept configured:

| Client | Accept |
| --- | --- |
| curl 7.88.1 | `*/*` |
| Ruby 4.0.7 `Net::HTTP.get`, `open-uri` | `*/*` |
| Node `fetch()` | `*/*` |
| wget 1.21.3 | `*/*` |
| HeadlessChrome 156 `fetch()`, XHR | `*/*` |
| HeadlessChrome 156 top-level navigation | `text/html,application/xhtml+xml,application/xml;q=0.9,…` |
| Python 3.11 `urllib` | none |
