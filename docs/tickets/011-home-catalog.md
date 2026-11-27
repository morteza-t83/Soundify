# 011 — Show Featured and All Tracks on Home

**Spec:** §§3, 5 · **Depends on:** 008

- **Featured** uses `/tracks/featured`; **All Tracks** uses `/tracks`. Track rows display title, artist, album, cover, and duration. Catalog requests send bearer auth so the API can return `is_favorite`.
- The `/tracks` list request supports optional filters such as `artist`. Home exposes only the two specified sections, with no filter UI, category framework, or inferred genres.
- Paginated lists offer **Load more** only when another page is available. A later-page failure retains existing rows and offers retry. Network-backed views distinguish loading, empty, and connection-error states and keep displayed data on temporary errors where possible.
