# 008 — Add signed-in navigation, Profile, and sign-out

**Spec:** §§2, 5, 6 · **Depends on:** 003, 004, 005

- Bottom navigation opens **Home**, **Search**, and **Library**. The top bar opens Profile, which shows account information, security settings with root/emulator status, and sign-out. There is no profile editing.
- Place the signed-in shell widget in Presentation. Keep route definitions, guards, and signed-in scope creation in `app/`.
- Explicit sign-out clears the local session immediately and returns the user to password sign-in without waiting for the server. With the tokens captured when sign-out starts, make one best-effort `/auth/logout` request using the access token as bearer auth and the refresh token in the body. Logout does not trigger a refresh.
- If a refresh for that session completes after sign-out, it cannot save tokens or replay its requests.
- A unit test completes an in-flight refresh after sign-out and verifies that the session stays cleared, no rotated tokens are saved, and no requests from the old session are replayed.
