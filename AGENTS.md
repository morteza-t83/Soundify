# Agent instructions

## Scope and reporting

- Treat [`spec.md`](docs/spec.md) as the single source of truth.
- Before implementing any ticket, read and follow [`implementation-design.md`](docs/implementation-design.md) for the project's architecture and implementation conventions.
- Avoid scope expansion and overengineering.
- Keep reports concise and in English.

## Code style

- Use clear names and self-explanatory code. Do not add comments or documentation comments to source code or tests, except when required by tooling or licensing.

## Verification and review

- For every ticket, Android emulator and physical-device testing are the user's responsibility. Never launch an emulator, install or run the app on either target, or perform device testing without explicit user permission.
- Chrome testing is allowed and encouraged for supported UI and navigation flows. Do not introduce Web-specific implementation changes solely to enable Chrome testing.
- Unit tests, static analysis, formatting, and build verification are allowed. Run the checks relevant to the change and report their results separately from manual verification.
- Avoid prolonged verification, repeated retries, and review-fix-review cycles. Get explicit approval before entering a repeated review cycle.
- Report verification blockers and provide a concise manual Android checklist when device verification is needed.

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

## Token Efficiency

- Read only files relevant to the current task.
- Avoid redundant file reads unless contents have changed or verification is necessary.
- Prefer targeted searches over broad repository scans.
- Limit command output to relevant information without hiding errors.
- Run targeted tests during implementation and the full test suite before completion.
- Keep progress updates and final reports concise and in English.
- Never sacrifice correctness, security, or review thoroughness for token efficiency.
