# 014 — Add and remove playlist tracks

**Spec:** §§1, 3 · **Depends on:** 012, 013

- Users can choose a destination playlist from an action next to a track. Inside a playlist, **Add tracks** reuses the paginated track search to select tracks.
- The track picker reuses the search ViewModel with its own instance, so its query and results are independent of the Search tab.
- Successful additions appear in the playlist. An `already_in_playlist` response shows a short message and never creates a duplicate row.
- Removing a track is available only inside its playlist. Successful removal updates that playlist’s displayed list.
