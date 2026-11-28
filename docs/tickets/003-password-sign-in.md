# 003 — Sign in with a password and protect signed-in routes

**Spec:** §§1, 2, 5 · **Depends on:** 001, 002

- The sign-in form requires a valid email address and a password. Successful password sign-in establishes a Provider-backed session and allows access to the main screens; an unauthenticated user cannot open them.
- Both access and refresh tokens are stored securely. Tokens are never written to `SharedPreferences`, and the password is not stored for biometric sign-in.
- Without an unlocked session, the startup route leads to password sign-in. Biometric startup is added in ticket 009.
- Reuse the onboarding language selector on the sign-in screen. Apply language changes immediately and persist them across launches.
