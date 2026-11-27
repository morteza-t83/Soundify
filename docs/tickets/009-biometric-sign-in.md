# 009 — Unlock a saved session with biometrics

**Spec:** §2 · **Depends on:** 004, 005, 008

- After initial password sign-in, users can opt in from security settings. On a later launch with biometrics enabled and available and a saved session present, run the root/emulator check before prompting for fingerprint or face authentication with `local_auth`.
- Keep the biometric adapter contract and `local_auth` implementation in Data. Application owns when to prompt and when to unlock the session.
- After biometric success, authenticate `GET /users/me` using the shared refresh mechanism before opening the main screens. Temporary network failures preserve the saved session and offer retry.
- If the biometric prompt is cancelled or fails, show password sign-in with a biometric retry option. If biometrics are off or unavailable, or there is no saved session, use password sign-in. After sign-out or confirmed invalidation, require password sign-in again.
