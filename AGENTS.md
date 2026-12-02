# AGENTS.md

First entry point for AI coding agents working in this repo.

## What this project is

DayStride (日拱) — final project for Tongji Mobile App Development 42040101. An AI self-discipline companion app for postgraduate-exam-prep students. SwiftUI + CoreML + MLX Swift (branch A) + DeepSeek API (optional cloud channel) + ARKit + WWDC 2026 features.

## Current state

- Repo skeleton only: README, AGENTS.md, .gitignore, CI workflow, scripts.
- Batch 0 (next): OpenSpec init + change `daystride-foundation` + SwiftPM package `DayStrideCore` (models + completion logic + unit tests).
- No xcodeproj yet, no UI yet, no model dependencies yet.

## Environment constraints (hard)

- Local machine is Windows: no Swift toolchain, no Xcode. Never claim "compiles" or "tests pass" locally.
- Build and test verification happens only in GitHub Actions CI (runner `xcode-27`).
- github.com:443 is blocked from this machine; pushes go through `scripts/push_via_api.py` (REST, api.github.com) and are executed by the assistant only.
- TRAE must not push, must not modify `.github/workflows/**`, must not trigger or wait for CI.
- No emoji anywhere. Code identifiers in English; docs in Chinese except README/AGENTS (English).

## Workflow rules

- Every behavior change goes through OpenSpec: create a change folder with proposal/tasks/design/specs delta, run `npx --no-install openspec validate --strict` before committing.
- One batch, one commit. Commit prefix: feat:/fix:/test:/docs:/ci:/chore:.
- New Swift files must be registered in Package.swift targets (batch 0); pbxproj registration rules will be added when the Xcode project appears.
- Discovery of unrelated problems: report only, do not fix silently.

## Verification commands (local, Windows)

- `npx --no-install openspec validate --all --strict`
- Brace/paren balance self-check on every changed .swift file.
- `python scripts/push_via_api.py` — assistant only, never TRAE.
