# 015 — List Favorites and synchronize likes

**Spec:** §§1, 3, 6 · **Depends on:** 011, 012, 013

- Favorites lists liked tracks and supports unliking. Home and Search use the authenticated `is_favorite` values for initial like status and allow liking and unliking.
- Application owns like state for the current signed-in session and shares it by track ID through Provider. All visible controls for the track update immediately, and the app allows at most one pending server change per track. Clear the shared like state when the session ends.
- A like request returning `409 already_favorited` confirms the liked state. Other failures restore the previous state and show an error.
- A unit test verifies that a failed optimistic like request restores the previous shared state.
- Favorites loads one page at a time and shows **Load more** only when the server reports another page. Append new tracks without duplicates and hide the control after the final page. Distinguish loading, empty, and connection-error states; preserve displayed tracks and retry the failed page on errors.
