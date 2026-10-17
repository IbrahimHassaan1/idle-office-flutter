# Business Requirements Document (BRD)
## Idle Office Tycoon

| Field | Value |
|---|---|
| Document type | BRD (input to Spec Kit `/speckit.constitution` → `/speckit.specify` → PRD) |
| Version | 1.0 |
| Date | 2026-10-07 |
| Owner | Ibrahim |
| Status | Draft for specification |

---

## 1. Executive Summary

Idle Office Tycoon is a casual idle/incremental game where the player starts as a one-desk startup and grows it into a global corporation. Players hire staff, buy equipment, unlock departments, and upgrade the office to earn money automatically, even while away. The core fantasy is *watching a tiny office become an empire* through simple taps, smart upgrade choices, and periodic "prestige" resets.

## 2. Business Objectives

| ID | Objective | Success Metric |
|---|---|---|
| BO-1 | Deliver a polished, fully playable idle game | Complete core loop + 10+ hours of content at launch |
| BO-2 | Achieve strong early retention | D1 ≥ 40%, D7 ≥ 15%, D30 ≥ 6% |
| BO-3 | Build a sustainable, non-intrusive monetization model | ARPDAU ≥ $0.05; rewarded-ad opt-in ≥ 30% of DAU |
| BO-4 | Encourage long-term engagement | Avg. session count ≥ 4/day; ≥ 25% of D7 players reach first prestige |
| BO-5 | Ship a portfolio-quality product | Stable (crash-free ≥ 99.5%), smooth 60 FPS on mid-range Android |

## 3. Scope

### 3.1 In Scope (v1.0)
- Single-player idle/tycoon gameplay
- Office floors with departments, staff, and upgrades
- Offline earnings
- Prestige system
- Achievements, daily rewards, and events (light)
- Rewarded ads and optional in-app purchases (IAP)
- Local save + optional cloud save
- Basic analytics and crash reporting
- Tutorial/onboarding

### 3.2 Out of Scope (v1.0)
- Real-time multiplayer or PvP
- Chat or social networks
- User-generated content
- Server-authoritative economy (v1 is client-authoritative with sanity checks)
- Web/desktop ports (future consideration)

## 4. Stakeholders

| Stakeholder | Interest |
|---|---|
| Product Owner / Developer (Ibrahim) | Vision, scope, delivery |
| Players (casual mobile gamers, 16–40) | Fun, progression, fairness |
| Future testers / reviewers | Quality, stability |
| Ad / IAP platform providers | Policy compliance |

## 5. Target Audience & Personas

- **Casual Cara** – plays in short bursts on commute; wants low effort, steady progress.
- **Optimizer Omar** – loves spreadsheets and efficiency; wants deep upgrade trees and prestige math.
- **Collector Sam** – enjoys cosmetics, achievements, and completing everything.

## 6. Game Concept Overview

**Genre:** Idle / Incremental / Tycoon
**Setting:** Modern office, from garage startup to skyscraper HQ
**Tone:** Light, humorous, corporate satire (coffee, meetings, "synergy")
**Session length:** 1–5 minutes active; long idle periods

### 6.1 Core Loop
1. Earn money (automatic + tap bonuses)
2. Spend money on staff, desks, and upgrades
3. Unlock new departments and floors
4. Income scales → repeat
5. Prestige ("IPO") for permanent multipliers → restart faster

### 6.2 Meta Loop
Daily rewards → events → achievements → cosmetics/office themes → long-term goals.

## 7. Business Requirements

Priority: **M** = Must, **S** = Should, **C** = Could

### 7.1 Core Gameplay
| ID | Requirement | Priority |
|---|---|---|
| BR-001 | The game shall generate income automatically over time from owned departments. | M |
| BR-002 | The player shall be able to tap to earn bonus income ("Work Hard" action). | M |
| BR-003 | The player shall purchase upgrades using in-game currency (Cash). | M |
| BR-004 | Upgrade costs shall scale with a defined growth curve (exponential/polynomial) configurable via data files. | M |
| BR-005 | The game shall support bulk-buy options (x1, x10, x100, Max). | S |
| BR-006 | The game shall support large numbers using a readable notation (K, M, B, T, scientific). | M |

### 7.2 Office & Progression
| ID | Requirement | Priority |
|---|---|---|
| BR-010 | The office shall contain multiple departments (e.g., Reception, HR, Sales, IT, R&D, Marketing, Finance, Executive). | M |
| BR-011 | Each department shall have levels, a base income rate, and upgrade tiers. | M |
| BR-012 | The player shall unlock new floors/buildings as milestones are reached. | M |
| BR-013 | The player shall be able to hire and upgrade employees with unique stat bonuses and rarity. | S |
| BR-014 | Managers shall automate departments (auto-collect/auto-upgrade). | M |
| BR-015 | The office shall visually update as it grows (animated characters, new furniture). | M |

### 7.3 Offline Progression
| ID | Requirement | Priority |
|---|---|---|
| BR-020 | The game shall calculate offline earnings when the player returns. | M |
| BR-021 | Offline earnings shall be capped (default 8h, upgradeable) and shown in a "Welcome Back" summary. | M |
| BR-022 | The player shall be able to boost offline earnings via rewarded ad (e.g., x2). | S |

### 7.4 Prestige System
| ID | Requirement | Priority |
|---|---|---|
| BR-030 | The player shall be able to "IPO" (prestige) to reset progress and earn permanent currency (Shares). | M |
| BR-031 | Shares shall provide permanent multipliers and unlock a Shareholder upgrade tree. | M |
| BR-032 | The game shall preview expected Shares before the player confirms prestige. | M |
| BR-033 | A second-tier prestige (e.g., "Acquisition") may be added post-launch. | C |

### 7.5 Engagement Features
| ID | Requirement | Priority |
|---|---|---|
| BR-040 | Daily login rewards with a streak mechanic. | S |
| BR-041 | Achievements with rewards (30+ at launch). | S |
| BR-042 | Timed events/random office events (e.g., "Power Outage", "Investor Visit") with risk/reward choices. | S |
| BR-043 | Daily/weekly quests. | C |
| BR-044 | Cosmetic office themes and character skins. | C |
| BR-045 | Push notifications for full offline cap / events (opt-in). | S |

### 7.6 Monetization
| ID | Requirement | Priority |
|---|---|---|
| BR-050 | Rewarded ads shall be opt-in only (boosts, offline x2, free chests). | M |
| BR-051 | No forced interstitial ads during the first session. | M |
| BR-052 | Optional IAP: Remove-Ads/VIP, premium currency (Gems), starter packs, permanent boosters. | S |
| BR-053 | All paid content shall be non-required to complete the game (no hard paywalls). | M |
| BR-054 | Purchase restore shall be supported. | M |

### 7.7 Onboarding & UX
| ID | Requirement | Priority |
|---|---|---|
| BR-060 | An interactive tutorial shall teach the core loop in under 3 minutes. | M |
| BR-061 | UI shall be usable one-handed in portrait orientation. | M |
| BR-062 | Settings: sound, music, haptics, notation, language, notifications. | M |
| BR-063 | Localization-ready (English at launch; Arabic as a priority follow-up, with RTL support). | S |
| BR-064 | Accessibility: scalable text, colorblind-safe indicators. | S |

### 7.8 Data, Save & Analytics
| ID | Requirement | Priority |
|---|---|---|
| BR-070 | Game state shall auto-save locally at regular intervals and on app pause/exit. | M |
| BR-071 | Optional cloud save with sign-in (anonymous → linked account). | S |
| BR-072 | Save data shall be versioned with migration support. | M |
| BR-073 | Analytics events for funnel, retention, economy, and ad/IAP (privacy-compliant, consent-based). | S |
| BR-074 | Crash and error reporting. | M |

## 8. Non-Functional Requirements

| ID | Category | Requirement |
|---|---|---|
| NFR-01 | Performance | Maintain 60 FPS on mid-range devices (e.g., 3 GB RAM, Android 10+); cold start < 4 s |
| NFR-02 | Battery/Data | Low battery drain; game fully playable offline |
| NFR-03 | Size | Install size < 100 MB |
| NFR-04 | Reliability | Crash-free sessions ≥ 99.5%; no save loss on kill/crash |
| NFR-05 | Security | Basic anti-tamper (time-cheat detection, save integrity checks); no sensitive data stored in plaintext |
| NFR-06 | Privacy | GDPR/COPPA-aware consent; no personal data collected without consent |
| NFR-07 | Maintainability | Game balance and content defined in data files (JSON/YAML), not hard-coded |
| NFR-08 | Testability | Economy simulation tests and unit tests for core math |
| NFR-09 | Compatibility | Android 8+ (primary); iOS considered post-launch |

## 9. Economy & Balance Requirements (High Level)

- **Currencies:** Cash (soft), Shares (prestige), Gems (premium, optional).
- Income formula must be data-driven: `income = base × level × multipliers`.
- Cost formula must be data-driven: `cost = base_cost × growth^level`.
- Time-to-first-prestige target: 45–90 minutes of play.
- Soft pacing: meaningful unlock roughly every 3–5 minutes early, stretching over time.
- A balancing simulator/spreadsheet is required before content lock.

## 10. Assumptions

- Single developer with AI-assisted workflow.
- Mobile-first, **Flutter** cross-platform (Flame engine optional for animation); Android is the test and launch platform.
- Client-side economy at v1.
- Art style: stylized 2D, flat/vector, lightweight sprites.

## 11. Constraints

- Solo development; limited budget for art/audio (use original or properly licensed assets).
- Must comply with Google Play policies (ads, IAP, data safety).
- Target device performance as in NFR-01.

## 12. Risks & Mitigations

| ID | Risk | Impact | Mitigation |
|---|---|---|---|
| R-1 | Economy imbalance causes stalls or runaway progress | High | Simulation tooling, data-driven tuning, playtests |
| R-2 | Scope creep | High | Strict MoSCoW; freeze v1 scope |
| R-3 | Number overflow / precision bugs | Med | Big-number library; unit tests |
| R-4 | Save corruption | High | Versioned saves, backup slot, atomic writes |
| R-5 | Low retention | High | Strong first-session design, daily hooks, analytics iteration |
| R-6 | Ad/IAP policy rejection | Med | Follow store guidelines early; test builds |
| R-7 | Asset production bottleneck | Med | Reusable sprite system, limited palette |

## 13. Dependencies

- Flutter SDK / game framework
- Ad SDK (e.g., AdMob), IAP plugin
- Backend for cloud save/analytics (e.g., Firebase)
- Art/audio asset pipeline

## 14. Milestones (Proposed)

| Milestone | Deliverable |
|---|---|
| M0 – Spec | Constitution, spec, plan, tasks via Spec Kit |
| M1 – Prototype | Core loop: income, upgrades, big numbers, save |
| M2 – Vertical Slice | 3 departments, tutorial, offline earnings, first prestige |
| M3 – Alpha | All departments, staff, events, achievements |
| M4 – Beta | Monetization, analytics, localization, balancing |
| M5 – Release | Store submission, soft launch, iteration |

## 15. Acceptance Criteria (Release)

- All **Must** requirements implemented and verified.
- First-time player completes tutorial and reaches first prestige without blockers.
- Offline earnings correct within tolerance across test scenarios.
- No data loss in kill/crash tests.
- NFR targets met on reference devices.
- Store compliance checklist passed.

## 16. Glossary

| Term | Meaning |
|---|---|
| Idle/Incremental | Game that progresses automatically over time |
| Prestige (IPO) | Reset for permanent bonuses |
| Shares | Prestige currency |
| Gems | Premium currency |
| ARPDAU | Average revenue per daily active user |
| D1/D7/D30 | Retention after 1/7/30 days |

---

# Appendix A — Spec Kit Workflow Guide

Use this BRD as source material. Run these in your project folder with your AI agent (e.g., Claude Code):

**1. Initialize**
```bash
uvx --from git+https://github.com/github/spec-kit.git specify init idle-office-tycoon --ai claude
cd idle-office-tycoon
```

**2. Constitution** (project principles)
```
/speckit.constitution Create principles for a polished mobile idle game: data-driven economy (no hard-coded balance), test-first for core math, save-data integrity and versioning, 60 FPS on mid-range Android, no forced paywalls, clean modular Flutter architecture.
```

**3. Specify** (this produces the PRD-style spec). Paste Sections 1–9 of this BRD:
```
/speckit.specify Build "Idle Office Tycoon", an idle/incremental tycoon game where the player grows a one-desk startup into a global corporation. [Paste the BRD content: core loop, departments, offline earnings, prestige (IPO), engagement features, monetization rules, onboarding, and NFRs.]
```

**4. Clarify** (resolve ambiguities)
```
/speckit.clarify
```

**5. Plan** (tech stack and architecture)
```
/speckit.plan Use Flutter with Flame for the office scene, Riverpod for state, Hive/Isar for local save, Firebase for cloud save and analytics, AdMob for rewarded ads, JSON-driven balance files, and a big-number library.
```

**6. Tasks → Analyze → Implement**
```
/speckit.tasks
/speckit.analyze
/speckit.implement
```

**Tip:** Specify one feature slice at a time for better results (e.g., 001-core-loop, 002-offline-earnings, 003-prestige, 004-monetization), then repeat steps 3–6 for each.
