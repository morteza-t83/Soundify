# 004 — Check root and emulator status before sign-in

**Spec:** §2 · **Depends on:** 003

- Before password sign-in, check for both root and emulator status. If either is detected, show a warning with **Proceed** and **Cancel**. **Proceed** continues the attempt; **Cancel** stops it and leaves sign-in available for another attempt.
- If neither is detected, show a short inline status below the sign-in controls. Expose the same check for biometric sign-in and its result for security settings.
- Keep device-check platform adapters in Data and the sign-in decision in Application. Presentation shows the warning and gathers the user's choice.
- Automatic token refresh does not run the sign-in warning.
