# 007 — Recover a password by email

**Spec:** §§2, 5 · **Depends on:** 003

- Users first request a recovery code by email, then submit a six-digit code and a new password of at least eight characters. Recovery uses the password-reset endpoints. After success, users sign in with the new password.
- Show a resend countdown and use `resend_after` when provided. On `429`, restart with the server wait time or 60 seconds if none is provided. When a code expires or runs out of attempts, direct the user to request a fresh one in the same flow.
- Email codes are available only for account verification and password recovery. There is no passwordless sign-in.
