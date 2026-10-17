# Idle Office Tycoon Constitution

## Core Principles

### I. Data-Driven Economy & Configurable Balance
Every economic variable in the game—including base income rates, department unlock tiers, cost growth exponents, prestige multipliers, and manager automation thresholds—MUST reside in structured, versioned data files (JSON/YAML) rather than hard-coded application logic. The game logic acts strictly as an execution engine over these balance matrices. Economy balance simulators and test suites must validate pacing before content is locked.

### II. Test-First Core Math & Big Number Reliability
All numerical progression, compounding rates, offline calculations, and prestige formulas MUST be developed test-first using rigorous unit and property tests. Idle games suffer catastrophic bugs if calculations lose precision or overflow; therefore, arbitrary-precision or formatted big-number math (supporting K, M, B, T, aa/scientific) MUST be encapsulated, fully tested against edge cases (zero time, massive time leaps, precision degradation), and verified for mathematical determinism.

### III. Save-Data Integrity, Versioning & Atomic Persistence
Player progression is inviolable. The persistence architecture MUST enforce atomic write operations, dual-slot save rotation (active save + verified backup), schema versioning, and upward migration handlers. Save state must automatically flush on application pause, lifecycle backgrounding, and at regular intervals. A corrupt or truncated write must safely recover from the backup slot without resetting player progress.

### IV. Mobile Performance & Resource Efficiency (60 FPS Standard)
The game must achieve and sustain 60 FPS on mid-range mobile hardware (e.g., Android 10+, 3 GB RAM) with cold startup times under 4 seconds. Visual office simulation (via Flame engine or custom renderers) must practice sprite batching, object pooling, and off-screen culling. The application must operate with minimal thermal footprint and battery drain, maintaining full functionality when completely offline. Total install size must remain under 100 MB.

### V. Ethical, Non-Intrusive Monetization
Monetization must never introduce hard paywalls or gate gameplay progress. All content must be achievable through active play and prestige progression. Rewarded video ads must be strictly opt-in (e.g., doubling offline gains, temporary 2x revenue boosts), and no forced interstitial advertisements shall be displayed during a player's first session. In-app purchases (IAPs) must provide convenience, cosmetic value, or ad-removal, with seamless transaction restoration.

### VI. Clean Modular Flutter Architecture
Codebase organization must follow clean architecture with unidirectional data flow:
- **Presentation Layer**: Flutter widgets and Flame game components for rendering, UI, animations, and input.
- **Application / State Layer**: Riverpod state notifiers managing immutable view models, decoupling business rules from widget lifecycles.
- **Domain Layer**: Pure Dart entities and simulation calculators containing zero framework dependencies, enabling isolated CLI and unit execution.
- **Data Layer**: Repositories abstracting Hive/Isar local storage, secure storage for anti-tamper timestamps, and optional Firebase cloud connectors.

## Technical & Quality Standards

- **Target Engine & Framework**: Flutter 3.x+ (Dart 3.x+), Flame engine for office isometric/2D visual scenes.
- **State Management**: Riverpod (`flutter_riverpod` / code-gen).
- **Persistence**: Hive / Isar for structured local document storage; flutter_secure_storage for checksums and epoch verification.
- **Monetization & Analytics**: Google Mobile Ads SDK (AdMob), Firebase Analytics, and Firebase Crashlytics.
- **Anti-Cheat & Sanity Checks**: Client-authoritative simulation with time-tamper detection (system clock deviation vs. monotonic uptime / network time anchor).

## Development Workflow & Quality Gates

1. **Gate 1 - Economy Validation**: Any new department, upgrade tier, or prestige scale must run through the balance simulator to ensure time-to-prestige targets (45–90 min for first prestige) are respected.
2. **Gate 2 - Mathematical & Regression Tests**: 100% test coverage on pure calculation logic (`lib/domain/calculators/`, `lib/domain/economy/`).
3. **Gate 3 - Lifecycle & Persistence Verification**: Every feature modifying game state must pass automated save/reload verification and pause/resume lifecycle tests.
4. **Gate 4 - Frame Budget Audit**: No UI widget or Flame component tick may exceed a 16.6ms frame budget on standard profiling benchmarks.

## Governance

This Constitution supersedes informal guidelines. Any proposed departure from these principles (e.g., introducing forced ads, hardcoding multipliers, skipping save migrations) requires formal documentation, architectural review, and an explicit amendment to this document.

**Version**: 1.0.0 | **Ratified**: 2026-10-17 | **Last Amended**: 2026-10-17
