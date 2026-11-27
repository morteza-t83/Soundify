# 012 — Search the catalog and ignore stale responses

**Spec:** §§1, 3, 5, 6 · **Depends on:** 008, 011

- Trim outer whitespace and send authenticated `/tracks?q=…` requests only for trimmed queries of at least three characters, 300 ms after the last edit. Display the server’s title, artist, and album matches without filtering them on the client.
- Bind results, **Load more**, and retry to the current query. Late pages from a previous query never appear in the current results.
- Search distinguishes loading, empty, and connection-error states. Show **Load more** only when another page exists, and retain current-query rows when a later page fails.
- A page-scoped search ViewModel coordinates debounce, pagination, retries, and stale responses. A unit test verifies that an old query’s response arriving after a newer query does not change the current results.
