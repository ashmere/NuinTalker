# ADR 0003 — GitHub Spec Kit as the development workflow

- Status: Accepted
- Date: 2026-04-26

## Context

The Dart codebase grew organically. Multiple pivots (joystick zones, blink, mouth, dwell, calibration) left untracked files, an `app_state_old.dart`, a TDD prescription in `CLAUDE.md` that the actual code base never met (one test file in the repo), and architecture decisions that are reconstructable only by reading commit messages.

We want this rewrite to keep its "why" alongside its "what" without anyone having to invent that discipline as they go.

## Decision

Adopt **GitHub Spec Kit** (https://github.com/github/spec-kit). Initialised via `uvx --from git+https://github.com/github/spec-kit specify init`. The kit installs:

- `.specify/templates/{spec,plan,tasks,checklist,constitution}-template.md` — templates.
- `.specify/memory/constitution.md` — project principles. Filled in for NuinTalker.
- `.claude/skills/speckit-*` — slash commands invoked from Claude Code as `/speckit-specify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-implement`, plus optional `/speckit-clarify`, `/speckit-analyze`, `/speckit-checklist`.

Each non-trivial change is required to produce `specs/NNN-name/spec.md`, then `plan.md`, then `tasks.md`, before code is written.

## Consequences

**Wins:**
- The "why" is captured per-feature. New contributors (or future agents) can read `specs/` to understand intent without reverse-engineering commits.
- The constitution (`.specify/memory/constitution.md`) is a single anchor for non-negotiables (privacy, dwell-only, no flashing, etc.). Reviewers and agents can refuse changes that violate it.
- Slash commands in Claude Code give a smooth path from idea to implementation without inventing process.

**Losses (accepted):**
- Overhead for tiny changes. Mitigated by an explicit "trivial" exception (typo fixes, automated dependency bumps, one-line bug fixes with documented root cause).

## Alternatives considered

- **Lightweight `docs/specs/NNN-name.md` markdown files.** Rejected — works, but lacks tool support; you have to remember the structure each time. Spec Kit gives templates + slash commands.
- **ADRs only.** Rejected — ADRs capture architectural choices, not feature acceptance criteria. We use ADRs *and* specs.
