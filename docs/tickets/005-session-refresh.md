# 005 — Refresh and invalidate saved sessions

**Spec:** §§2, 6 · **Depends on:** 003

- Concurrent eligible `401` responses share one in-flight refresh in `SessionStore` through the interceptor's injected refresh operation. On success, the store saves the rotated pair and the interceptor retries each failed request at most once with the newer access token.
- A late eligible `401` for a token that has already been replaced uses the current token without starting a second refresh. A failed refresh does not trigger itself again.
- A refresh timeout, connectivity failure, or server `5xx` preserves the saved session and offers retry. A refresh `401` or `403` clears the session and requires password sign-in, without a separate logout call.
- A unit test with controlled responses verifies that concurrent eligible `401` responses trigger exactly one refresh and each failed request is retried at most once with the rotated access token.

## Retry UI ownership

Ticket 005 preserves the session on temporary refresh failures and returns the typed failure to the failed action's caller, allowing another attempt. User-facing retry belongs to the relevant protected-screen tickets (008–009 and 011–017), alongside their loading and error states. No global retry UI is added here; the retry requirement in spec §§2–3 remains unchanged.

Sign-in persistence and refresh persistence deliberately remain separate: cancelling a password attempt removes its unaccepted write, while refresh preserves an existing session. Store disposal alone does not invalidate persisted credentials or clear a write already in progress.
