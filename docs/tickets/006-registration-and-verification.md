# 006 — Register and verify an account by email

**Spec:** §§2, 5 · **Depends on:** 003

- Registration requires a username, a valid email address, and a password of at least eight characters. Successful registration creates an unverified account and sends a six-digit email code. The account can sign in only after verification; verifying the account does not establish a session.
- Keep verification state in memory. After a full app close, reopen verification only when password sign-in returns `account_not_verified`, using the email from that attempt. Opening verification does not send a code; users can enter an existing code or manually request another.
- After registration sends the first code, show a 60-second resend countdown, using `resend_after` when provided. On `429`, restart with the server wait time or 60 seconds if none is provided. When a code expires or runs out of attempts, direct the user to request a fresh one in the same flow.
