# Agent instructions

## Scope and reporting

- Treat [`spec.md`](docs/spec.md) as the single source of truth.
- Before implementing any ticket, read and follow [`implementation-design.md`](docs/implementation-design.md) for the project's architecture and implementation conventions.
- Avoid scope expansion and overengineering.
- Keep reports concise and in English.

## Code style

- Use clear names and self-explanatory code. Do not add comments or documentation comments to source code or tests, except when required by tooling or licensing.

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
