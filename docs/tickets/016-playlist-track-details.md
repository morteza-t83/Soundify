# 016 — Show track details and like controls from playlists

**Spec:** §3 · **Depends on:** 013, 015

- Playlist rows have no like icon. **Track details** in a playlist row menu opens a dialog.
- Opening the dialog sends an authenticated `GET /tracks/{id}`; listing playlist rows does not issue those requests. The dialog distinguishes loading and connection errors and offers retry.
- The dialog shows the like state and control, treating a missing `is_favorite` in the detail response as `false`. Its like control uses the shared per-track state and mutation behavior.
