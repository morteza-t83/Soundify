# 013 — List and manage private playlists

**Spec:** §3 · **Depends on:** 008

- Library contains **Playlists** and **Favorites** tabs. Users can list and open their own playlists, create one, edit its name and description, and delete it. There are no visibility or sharing controls.
- Playlist detail shows the full track list in server order with no **Load more**. Where the playlist list is paginated, **Load more** appears only when another page exists.
- The playlist views distinguish loading, empty, and connection-error states. A temporary failure offers retry and retains displayed data where possible.
