# Agent instructions

## Scope and reporting

- Treat [`spec.md`](docs/spec.md) as the single source of truth.
- Before implementing any ticket, read and follow [`implementation-design.md`](docs/implementation-design.md) for the project's architecture and implementation conventions.
- Avoid scope expansion and overengineering.
- Keep reports concise and in English.

## Code style

- Use clear names and self-explanatory code. Do not add comments or documentation comments to source code or tests, except when required by tooling or licensing.

## Verification and review

- Android emulator and physical-device testing are the user's responsibility. Unless explicitly requested, never launch an emulator, install or run the app on an emulator or physical device, or perform automated device testing.
- Run relevant unit tests, static analysis, and formatting checks. Report what was verified automatically separately from what still needs manual verification.
- When runtime verification is required, provide a concise manual testing checklist.
- Report blockers instead of repeatedly retrying failed builds or checks.
- Get explicit approval before entering repeated review-fix-review cycles.

## Git workflow

- Create a branch from the latest `master` for each ticket, named `<type>/<ticket-id>-<short-description>`.
- Use one PR per ticket, targeting `master`.
- Follow Conventional Commits.
- Require explicit user authorization before committing, pushing, creating PRs, or merging.
- Never commit or push directly to `master`. Never force-push.

## Skills

- Skip automatic commits in `/implement` unless explicitly authorized.
- Do not use the `/implement-spec` integration-branch or automatic Git workflow.
- Preserve all non-conflicting skill behavior.
