# 2451316-DayStride

Tongji University Mobile App Development (42040101) final project.

**DayStride (日拱)** — an AI-powered self-discipline companion for postgraduate-exam-prep students. Health direction: from tool-based discipline to emotional companionship, from generic plans to personalized health plans.

## Status

- Planning docs (Chinese): `../2451316-DayStride-规划/` — project plan, ADRs, glossary, upgrade research, Scenario A launch prep.
- Repo stage: skeleton only. Batch 0 (OpenSpec + SwiftPM core) in progress.

## Stack

SwiftUI · CoreML · MLX Swift (branch A) · DeepSeek API (optional cloud channel) · ARKit (SE2 real device) · WWDC 2026 features

## Collaboration model

- TRAE edits code and commits locally only; it never pushes and never triggers CI.
- The assistant owns pushing (REST API script, github.com:443 is blocked locally), CI, and artifact review.
- See `AGENTS.md` for rules an AI agent must follow in this repo.
