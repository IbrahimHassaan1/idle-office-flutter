# Feature Specification: Idle Office Tycoon Core System

**Feature Branch**: `001-idle-office-tycoon`  
**Created**: 2026-10-17  
**Status**: Ready for Implementation Planning  
**Input**: Business Requirements Document (BRD_Idle_Office_Tycoon.md v1.0)

---

## 1. Executive Summary & Product Vision

**Idle Office Tycoon** is a casual idle/incremental mobile management game built in Flutter. The player starts as an underdog single-desk entrepreneur in a tiny garage and progressively expands into a multinational corporate empire across towering skyscrapers. Players earn income automatically from staffed departments, tap for rapid work bursts, purchase compounding upgrades, recruit managers for automation, calculate offline gains, and execute strategic IPO resets ("Prestige") to earn permanent shareholder multipliers.

The design emphasizes:
- Fast, rewarding gameplay loops (1–5 minute active sessions with long idle progression).
- Humorous corporate satire (coffee runs, boardroom buzzwords, synergy sprints).
- High visual appeal with 60 FPS animated office dioramas.
- 100% fair, non-intrusive monetization (no forced paywalls, opt-in rewarded ads only).

---

## 2. User Scenarios & Prioritized User Stories

### User Story 1: Core Idle Generation & Active Tapping (Priority: P1 - MVP Core)
**Description**: As a player starting a new office, I want my active desk to earn revenue continuously and allow me to tap to earn immediate bonus cash, so I can buy my first desk upgrades and experience the fundamental feedback loop.

**Why this priority**: Without the fundamental tap-and-earn mechanic and compounding cost-upgrade engine, no other game system can function. This is the foundational MVP slice.

**Independent Test**: Can be verified in isolation by launching a headless game loop or simple screen, verifying passive ticking adds Cash at `base_income * level * mult`, tapping increments Cash by the tap-power formula, and purchasing an upgrade subtracts cost and increases rate according to `cost = base_cost * growth^level`.

**Acceptance Scenarios**:
1. **Given** a new game state with Level 1 Reception, **When** 1 second elapses, **Then** Cash increases by the calculated per-second income rate.
2. **Given** the office screen, **When** the player taps the "Work Hard" button/desk, **Then** instant bonus cash is awarded, a floating "+$X" visual prompt appears, and the tap counter/cooldown responds smoothly.
3. **Given** the player has $50 Cash and an upgrade costs $45, **When** the player taps "Upgrade", **Then** $45 is deducted, the department level increments to 2, and the income rate updates instantly.
4. **Given** large currency amounts, **When** displayed in the UI, **Then** values format into human-readable compact notation (e.g., $1.25K, $4.50M, $12.80B, $3.10T) without precision loss.

---

### User Story 2: Department Expansion & Manager Automation (Priority: P1 - Content Progression)
**Description**: As an expanding business owner, I want to unlock new departments (HR, Sales, IT, R&D, Marketing, Finance, Executive) and hire managers so that revenue scales exponentially and departments run automatically without manual clicks.

**Why this priority**: Multi-department scaling and automation are the core progression drivers that keep players engaged after the first 3 minutes.

**Independent Test**: Can be tested by progressing Cash to unlock thresholds, unlocking a department, verifying it produces its own revenue stream, hiring a manager, and confirming auto-collection triggers without user input.

**Acceptance Scenarios**:
1. **Given** a player reaches the unlock threshold for "Sales Department", **When** they purchase the unlock, **Then** the Sales department appears in the office floor plan, opens its upgrade track, and begins generating independent revenue.
2. **Given** an unautomated department, **When** the player hires a department manager, **Then** the manager icon activates, and income is continuously collected and pooled into total Cash automatically.
3. **Given** the upgrade panel, **When** the player toggles bulk-buy modes (x1, x10, x100, Max), **Then** cost displays and upgrade increments adjust dynamically to reflect the batch purchase calculation.
4. **Given** milestone levels (e.g., Lv 25, 50, 100), **When** a department reaches a milestone, **Then** a milestone speed multiplier (e.g., 2x, 4x) applies to its revenue rate.

---

### User Story 3: Offline Progression & Robust Save System (Priority: P1 - Retention Pillar)
**Description**: As a mobile player who closes the game, I want my office to continue working while I am away, so that when I return, I receive a "Welcome Back" summary with capped offline earnings and find my game state fully intact.

**Why this priority**: Idle games rely entirely on the anticipation of returning to accumulated offline gains. Save corruption or lost progress destroys player trust instantly.

**Independent Test**: Can be tested by saving state with timestamp $T_0$, advancing system clock or simulating app resume at $T_0 + \Delta t$, verifying earnings equal `rate * min(\Delta t, max_offline_cap)`, and checking that atomic dual-slot serialization survives simulated hard kills.

**Acceptance Scenarios**:
1. **Given** an active game with an automated income rate of $1,000/sec, **When** the player exits the app and returns after 2 hours (7,200 seconds), **Then** a "Welcome Back" dialog displays calculating $7.2M Cash earned.
2. **Given** an offline cap of 8 hours, **When** a player returns after 24 hours away, **Then** earnings are capped at exactly 8 hours of passive income.
3. **Given** the game is running, **When** the OS sends an app pause or lifecycle suspend event, **Then** the current state is serialized atomically to disk with a backup slot rotation.
4. **Given** a corrupted primary save file, **When** the game boots, **Then** the recovery subsystem detects the invalid checksum and transparently restores the verified backup slot.

---

### User Story 4: Prestige System (IPO & Shareholder Multipliers) (Priority: P1 - Long-Term Loop)
**Description**: As a late-stage startup founder who has hit a progression plateau, I want to execute an IPO (Initial Public Offering) to reset my office and cash in exchange for permanent Shares, so that my subsequent runs generate income significantly faster.

**Why this priority**: The prestige mechanic is the linchpin that enables infinite progression scaling and prevents the economy from stagnating.

**Independent Test**: Can be tested by feeding an economy state with cumulative career earnings, verifying the IPO valuation formula generates correct Shares, previewing the valuation in an IPO modal, confirming the reset clears soft cash and department levels while retaining Shares, and verifying that the permanent multiplier applies to the new run.

**Acceptance Scenarios**:
1. **Given** cumulative lifetime earnings exceeding the prestige threshold ($10M+), **When** the player navigates to the Executive/IPO tab, **Then** an IPO preview shows exact Shares to be claimed and the resulting multiplier boost.
2. **Given** the player confirms the IPO, **When** the reset executes, **Then** cash and department levels reset to initial seed values, earned Shares are credited, and the global multiplier `1 + (Shares * bonus_per_share)` immediately boosts new income.
3. **Given** accumulated Shares, **When** visiting the Shareholder Boardroom upgrade tree, **Then** the player can spend Shares on permanent perks (e.g., +25% Tap Value, +2hr Offline Cap, -10% Department Costs).

---

### User Story 5: Engagement Features (Daily Rewards, Events, Achievements) (Priority: P2 - Engagement & Depth)
**Description**: As a returning player, I want daily login streak rewards, achievement milestones with rewards, and dynamic office events (e.g., "Investor Visit", "Coffee Machine Breakdown") so that daily play feels dynamic and rewarding.

**Why this priority**: Boosts Day 1 to Day 30 retention and adds variety beyond pure numeric growth.

**Independent Test**: Can be tested by triggering calendar day advances, verifying daily streak claims, unlocking achievements upon reaching milestones, and simulating random event triggers with choice branches.

**Acceptance Scenarios**:
1. **Given** the player logs in on consecutive days, **When** opening the app, **Then** the Daily Login calendar prompts the current day's reward and advances the streak counter.
2. **Given** an achievement condition (e.g., "Hire 10 Managers"), **When** fulfilled, **Then** an achievement notification banner triggers and awards premium currency (Gems).
3. **Given** an active session, **When** a random event occurs (e.g., "Surprise Inspection"), **Then** a modal presents two options: a conservative choice and a risky reward choice with defined probabilistic outcomes.

---

### User Story 6: Ethical Monetization (Rewarded Ads & Non-Intrusive IAP) (Priority: P2 - Commercial Sustainability)
**Description**: As a player who wants to accelerate progress, I want the option to watch a rewarded video ad to double my offline earnings or activate a temporary frenzy boost, or purchase permanent convenience items (VIP / Remove Ads) without facing any forced paywalls.

**Why this priority**: Ensures business viability (ARPDAU target $0.05) while preserving player goodwill and complying with Google Play policies.

**Independent Test**: Can be tested via mock ad provider and sandbox IAP services, verifying that rewarded video completion callbacks double offline claim amounts, and sandbox purchases grant VIP ad-free status and restore correctly.

**Acceptance Scenarios**:
1. **Given** the "Welcome Back" offline earnings dialog, **When** the player taps "Watch Ad for 2x", **Then** a rewarded video plays, and upon successful completion, the collected amount is multiplied by 2.
2. **Given** the active game screen, **When** an "Adrenaline Boost / Coffee Run" ad is opted into, **Then** all department income is boosted by 2x for a duration of 20 minutes (stackable up to 2 hours).
3. **Given** the in-game store, **When** a player purchases "VIP Founder Pack" (No Forced Ads + Permanent +10% Speed), **Then** all interstitial ads are disabled forever, and purchase state is permanently recorded with store receipt verification.
4. **Given** a new install or reinstalled device, **When** the player taps "Restore Purchases", **Then** the system contacts the store receipt provider and reinstates non-consumable entitlements.

---

### User Story 7: Onboarding, Accessibility & Polish (Priority: P3 - Usability & Ergonomics)
**Description**: As a first-time player, I want an intuitive, unobtrusive tutorial that guides me through my first desk and upgrade within 3 minutes, rendered with smooth animations in a comfortable one-handed portrait layout.

**Why this priority**: Minimizes early drop-off and ensures the game runs at a stable 60 FPS on mid-range Android devices.

**Independent Test**: Can be tested on clean install state, verifying tutorial spotlight pointers guide step-by-step without blocking UI, UI responds to one-handed thumb navigation, and frame profiling maintains 60 FPS.

**Acceptance Scenarios**:
1. **Given** a first-time user launch, **When** the game opens, **Then** an animated assistant guides the player to tap for initial funds, purchase Desk 1, and hire their first receptionist within 180 seconds.
2. **Given** all interactive UI components, **When** tested on various screen aspect ratios (16:9 to 21:9), **Then** all primary buttons remain easily reachable within the lower half of the portrait screen.
3. **Given** the Settings menu, **When** the player adjusts sound effects, music, haptic feedback, or number formatting notation, **Then** the game immediately adopts the user preference.

---

## 3. Edge Cases & Boundary Handling

1. **Extreme Number Formatting & Overflow Prevention**:
   - Currency and level values can exceed double-precision IEEE-754 limit ($1.79 \times 10^{308}$). The economy engine MUST use an arbitrary-precision or mantissa-exponent big-number class (`BigNumber(mantissa, exponent)`).
   - Division by zero or negative costs must throw handled domain errors and never corrupt state.

2. **Time-Cheat & Clock Manipulation Detection**:
   - If device time is rolled forward by the user and then rolled backward, offline calculation MUST verify elapsed time against monotonic system uptime (`SystemClock.elapsedRealtime()`) and trusted network NTP time where available.
   - Negative elapsed time ($\Delta t < 0$) MUST be clamped to 0 without penalty or corrupting save.

3. **Crash During Save File Serialization**:
   - Save routines must write to a temporary file (`save.json.tmp`), calculate SHA-256 checksum, atomically rename to `save.json`, and retain `save.json.bak`. If the write is interrupted mid-flight, the app falls back to the intact backup file.

4. **Rapid Tapping & Input Throttling**:
   - High-frequency tapping (e.g., auto-clickers or multi-finger taps) must be buffered and aggregated per frame or tick cycle rather than triggering separate state writes or audio events, preventing audio glitching and frame drops.

5. **Ad Unavailable / Network Timeout**:
   - If an ad fails to load or the player has no internet connection, rewarded ad buttons must gracefully state "Ad Not Ready" or offer a gems fallback without freezing the interface.

---

## 4. Requirements Traceability Matrix

### Functional Requirements (Mapped to BRD IDs)

| Spec ID | BRD Ref | Requirement Statement | Priority |
|---|---|---|---|
| **FR-001** | BR-001 | System MUST generate income automatically over time from unlocked departments based on data-driven rates. | P1 (Must) |
| **FR-002** | BR-002 | Player MUST be able to tap to earn immediate bonus income ("Work Hard" action). | P1 (Must) |
| **FR-003** | BR-003 | Player MUST purchase upgrades using in-game soft currency (Cash). | P1 (Must) |
| **FR-004** | BR-004 | Upgrade costs MUST scale with exponential growth curves configured strictly in external JSON balance files. | P1 (Must) |
| **FR-005** | BR-005 | System MUST support bulk-buy toggles (x1, x10, x100, Max) calculated analytically via geometric series formulas. | P1 (Should) |
| **FR-006** | BR-006 | System MUST represent large numbers cleanly using standardized compact notation (K, M, B, T, aa/ab or scientific). | P1 (Must) |
| **FR-010** | BR-010 | Office MUST support 8 distinct departments: Reception, HR, Sales, IT, R&D, Marketing, Finance, Executive. | P1 (Must) |
| **FR-011** | BR-011 | Each department MUST feature levels, base income, milestone thresholds, and upgrade tiers. | P1 (Must) |
| **FR-012** | BR-012 | System MUST support floor and building expansions as milestones and net worth targets are achieved. | P2 (Must) |
| **FR-013** | BR-013 | Player MUST be able to recruit and upgrade departmental staff with distinct trait modifiers. | P2 (Should) |
| **FR-014** | BR-014 | Managers MUST automate department collection and provide secondary operational efficiency boosts. | P1 (Must) |
| **FR-015** | BR-015 | Office visual diorama MUST visually upgrade equipment, desks, and worker animations as levels advance. | P2 (Must) |
| **FR-020** | BR-020 | System MUST calculate accumulated offline earnings upon app resume based on elapsed time and passive rates. | P1 (Must) |
| **FR-021** | BR-021 | Offline earnings MUST be capped at a configurable default (8 hours, upgradeable) and summarized in a modal. | P1 (Must) |
| **FR-022** | BR-022 | Player MUST be able to double offline earnings via rewarded video ad opt-in. | P2 (Should) |
| **FR-030** | BR-030 | Player MUST be able to execute an IPO (Prestige reset) to reset soft progress and claim permanent Shares. | P1 (Must) |
| **FR-031** | BR-031 | Shares MUST grant compounding permanent revenue multipliers and unlock the Shareholder Upgrade Tree. | P1 (Must) |
| **FR-032** | BR-032 | System MUST provide an exact preview of pending Shares and multiplier boosts prior to prestige confirmation. | P1 (Must) |
| **FR-040** | BR-040 | System MUST provide daily login rewards with progressive 7-day streak mechanics. | P2 (Should) |
| **FR-041** | BR-041 | System MUST track 30+ achievement conditions awarding premium currency (Gems). | P2 (Should) |
| **FR-042** | BR-042 | System MUST trigger timed corporate events (e.g., Power Outage, Whistleblower, Pitch Day) with choice trees. | P2 (Should) |
| **FR-045** | BR-045 | System MUST support opt-in local notifications for full offline earnings cap and daily reward ready. | P2 (Should) |
| **FR-050** | BR-050 | Rewarded ads MUST be 100% opt-in (production multipliers, offline doubling, free supply crates). | P1 (Must) |
| **FR-051** | BR-051 | Zero forced interstitial ads during the player's initial onboarding and first session. | P1 (Must) |
| **FR-052** | BR-052 | Optional IAPs MUST include Remove Ads/VIP Founder, Gem bundles, and permanent utility perks. | P2 (Should) |
| **FR-053** | BR-053 | Entire game MUST be playable and completable without spending real-world money (no hard paywalls). | P1 (Must) |
| **FR-054** | BR-054 | System MUST support seamless In-App Purchase restoration across reinstalls. | P1 (Must) |
| **FR-060** | BR-060 | System MUST feature an interactive onboarding tutorial teaching core mechanics in under 3 minutes. | P1 (Must) |
| **FR-061** | BR-061 | All user interfaces MUST be fully operable with one thumb in portrait orientation. | P1 (Must) |
| **FR-070** | BR-070 | Game state MUST auto-save locally to disk on a 30-second cadence and immediately on lifecycle pause/exit. | P1 (Must) |
| **FR-071** | BR-071 | System MUST support optional cloud save synchronization via Firebase Authentication and Firestore. | P2 (Should) |
| **FR-072** | BR-072 | Save data structure MUST include a schema version integer with automated upward migration scripts. | P1 (Must) |

---

### Non-Functional Requirements (Mapped to BRD IDs)

| Spec ID | Category | Requirement Statement |
|---|---|---|
| **NFR-001** | Performance | Game engine MUST maintain steady 60 FPS on mid-range Android devices (3 GB RAM, Android 10+); cold start < 4.0 seconds. |
| **NFR-002** | Battery & Offline | Low battery consumption; core gameplay and offline calculation MUST be 100% functional without internet connectivity. |
| **NFR-003** | App Footprint | Total compressed APK/AAB download footprint MUST remain under 100 MB. |
| **NFR-004** | Save Reliability | Crash-free session rate $\ge 99.5\%$; dual-slot atomic write rotation ensures zero progress loss on application kill. |
| **NFR-005** | Anti-Tamper | Client validation against clock reversal and checksum-validated save files; no unencrypted sensitive data in plaintext. |
| **NFR-006** | Privacy | Full GDPR, CCPA, and COPPA compliance with explicit consent dialogs for analytics and personalized ad tracking. |
| **NFR-007** | Maintainability | All economic balance curves, department rates, costs, and text strings MUST be decoupled into external JSON/YAML assets. |
| **NFR-008** | Testability | Deterministic unit test coverage $\ge 90\%$ across all pure domain calculation and simulation libraries. |
| **NFR-009** | Compatibility | Full primary compatibility with Android 8.0+ (API Level 26+), with iOS 14+ architectural readiness. |

---

## 5. Out of Scope for Version 1.0

- Real-time multiplayer, corporate guilds, or player-versus-player (PvP) market battles.
- In-game global chat, private messaging, or social networking feeds.
- User-generated content (custom office design sharing or custom avatar uploads).
- Server-authoritative anti-cheat backend (V1 uses local client authority with monotonic integrity validation).
- Desktop or web browser releases (V1 is exclusively optimized for mobile portrait form factors).
