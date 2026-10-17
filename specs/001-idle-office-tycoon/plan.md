# Implementation Plan: Idle Office Tycoon Core System

**Branch**: `001-idle-office-tycoon` | **Date**: 2026-10-17 | **Spec**: [specs/001-idle-office-tycoon/spec.md](file:///c:/Users/ibrah/Downloads/Project%20idle%20office/specs/001-idle-office-tycoon/spec.md)

---

## 1. Summary

Idle Office Tycoon is an incremental casual management game for Android (and future iOS) developed with Flutter 3.x and the Flame engine. The technical plan establishes an uncoupled, high-performance architecture separating deterministic pure-Dart simulation logic from rendering. It features a custom `BigNumber` mathematical class to eliminate IEEE-754 precision degradation, an atomic dual-slot local persistence engine preventing save corruption, data-driven balance configuration files in JSON, an analytical geometric series solver for bulk upgrades, and an ethical, 100% opt-in monetization pipeline (AdMob rewarded ads + non-intrusive IAPs).

---

## 2. Technical Context

- **Language & Runtime**: Dart 3.3+ / Flutter 3.19+ (sound null-safety)
- **Primary Dependencies**:
  - `flame: ^1.18.0` (isometric 2D diorama rendering, sprite batching, game loop)
  - `flutter_riverpod: ^2.5.1` & `riverpod_annotation: ^2.3.5` (reactive state management)
  - `hive_flutter: ^1.1.0` (high-speed local document storage)
  - `flutter_secure_storage: ^9.0.0` (tamper-evident checksums & monotonic anchors)
  - `google_mobile_ads: ^5.0.0` (rewarded video ads)
  - `in_app_purchase: ^3.1.13` (VIP ad removal, Gems, purchase restore)
  - `firebase_core: ^2.27.0`, `firebase_analytics: ^10.8.0`, `firebase_crashlytics: ^3.4.18`
- **Storage**: Dual-slot atomic file rotation (`save_active.dat` + `save_backup.dat`) with SHA-256 integrity verification.
- **Testing**: `flutter_test` (unit, widget, integration), headless simulation CLI (`bin/simulate_economy.dart`).
- **Target Platform**: Android 8.0+ (API Level 26+) primary; iOS 14+ architectural readiness.
- **Performance Goals**: 60 FPS locked frame budget ($\le 16.6\text{ms}$ frame time), cold launch to interactive $< 3.5\text{s}$, memory footprint $< 180\text{ MB RAM}$.
- **Constraints**: 100% offline-playable; total compressed install footprint $< 100\text{ MB}$; zero forced interstitials in first session; zero progress loss on crash/kill.

---

## 3. Constitution Check

*All gates passed before Phase 0 & Phase 1 design.*

| Gate | Principle | Status | Validation Strategy |
|---|---|---|---|
| **Gate 1: Data-Driven Economy** | Principle I | **PASSED** | All balance variables isolated into `assets/data/departments.json`, `upgrades.json`, and `prestige.json`. Verified via `bin/simulate_economy.dart`. |
| **Gate 2: Test-First Core Math** | Principle II | **PASSED** | 100% pure domain decoupling. `BigNumber` and `EconomyCalculator` contain zero Flutter/UI imports and are verified via unit tests. |
| **Gate 3: Save-Data Integrity** | Principle III | **PASSED** | Dual-slot file rotation (`save_active` / `save_backup`) with SHA-256 checksums and automated schema migration pipeline. |
| **Gate 4: Mobile Performance** | Principle IV | **PASSED** | Flame sprite batching and canvas pooling isolate animations from Flutter widget rebuilds; UI uses Riverpod granular selectors. |
| **Gate 5: Ethical Monetization** | Principle V | **PASSED** | Zero forced paywalls; rewarded ads strictly opt-in; no forced interstitials in initial player journey. |

---

## 4. Project Structure & Concrete Code Layout

```text
idle-office-tycoon/
├── assets/
│   ├── data/
│   │   ├── departments.json           # Department stats, base costs, growth rates, milestones
│   │   ├── upgrades.json              # Global & department upgrade tiers
│   │   ├── prestige.json              # Share formula parameters & Shareholder tree
│   │   ├── events.json                # Dynamic office events & choices
│   │   └── achievements.json          # 30+ achievement conditions & rewards
│   ├── images/
│   │   ├── characters/                # Worker & manager spritesheets
│   │   ├── office/                    # Isometric desks, floors, decorations
│   │   └── ui/                        # Icons, badges, currency glyphs
│   └── audio/
│       ├── sfx/                       # Tap clicks, cash registers, level up fanfare
│       └── music/                     # Relaxed corporate elevator lo-fi loops
├── bin/
│   └── simulate_economy.dart          # Headless command-line economy pacing simulator
├── lib/
│   ├── main.dart                      # App bootstrap, Riverpod ProviderScope, orientation lock
│   ├── core/
│   │   ├── constants/                 # App-wide visual & timing constants
│   │   ├── errors/                    # Domain failures & exception hierarchy
│   │   ├── formatters/                # Number formatting (K, M, B, T, scientific)
│   │   └── utils/                     # Time utilities & monotonic clock wrappers
│   ├── domain/
│   │   ├── models/
│   │   │   ├── big_number.dart        # Arbitrary-precision mantissa-exponent math
│   │   │   ├── department.dart        # Department entity & milestone definitions
│   │   │   ├── upgrade.dart           # Upgrade entity & multipliers
│   │   │   ├── manager.dart           # Manager entity & automation attributes
│   │   │   ├── prestige.dart          # Shares, IPO state, shareholder perks
│   │   │   ├── offline_summary.dart   # Offline earnings summary model
│   │   │   └── game_state.dart        # Immutable root aggregate state
│   │   └── services/
│   │       ├── economy_calculator.dart# Analytical formulas (rates, bulk costs, max buy)
│   │       ├── offline_simulator.dart # Time-delta calculation with anti-tamper validation
│   │       └── prestige_calculator.dart# Share valuations & multiplier curves
│   ├── data/
│   │   ├── datasources/
│   │   │   ├── balance_local_ds.dart  # JSON asset loader & parser
│   │   │   └── save_file_ds.dart      # Low-level atomic file I/O & SHA-256 checks
│   │   └── repositories/
│   │       ├── balance_repository.dart# Implements IBalanceRepository
│   │       └── save_repository.dart   # Implements IPersistenceRepository (dual-slot)
│   ├── application/
│   │   ├── game_loop/
│   │   │   └── game_ticker.dart       # High-frequency simulation tick controller (10 Hz)
│   │   ├── providers/
│   │   │   ├── game_state_provider.dart# Root Riverpod StateNotifier
│   │   │   ├── department_provider.dart# Per-department selectors
│   │   │   ├── offline_provider.dart  # Lifecycle pause/resume handler
│   │   │   └── prestige_provider.dart # IPO reset actions
│   │   └── services/
│   │       ├── audio_service.dart     # Sound effects & background music pool
│   │       ├── ad_service.dart        # AdMob rewarded video integrations
│   │       └── iap_service.dart       # In-App Purchase and restore manager
│   └── presentation/
│       ├── flame/
│       │   ├── office_game.dart       # FlameGame subclass managing office canvas
│       │   ├── components/            # FloorComponent, DeskComponent, WorkerComponent
│       │   └── effects/               # FloatingTextComponent (+$$ tap particles)
│       ├── screens/
│       │   ├── game_screen.dart       # Main view combining Flame diorama & HUD
│       │   └── splash_screen.dart     # Fast cold-start loader & save verifier
│       ├── widgets/
│       │   ├── hud/                   # Top cash bar, shares counter, boost badge
│       │   ├── upgrade_sheet/         # Bottom sliding drawer for department upgrades
│       │   ├── bulk_buy_toggle.dart   # x1, x10, x100, Max switcher
│       │   └── modals/                # WelcomeBackDialog, IpoConfirmModal, EventDialog
│       └── theme/
│           ├── app_colors.dart        # Curated corporate palette
│           └── text_styles.dart       # Custom typography & hierarchy
├── test/
│   ├── domain/
│   │   ├── big_number_test.dart       # 100% coverage on mantissa-exponent math
│   │   ├── economy_calculator_test.dart# Bulk-buy geometric series & income tests
│   │   ├── offline_simulator_test.dart# Capping, clock rollback, and resume tests
│   │   └── prestige_calculator_test.dart# IPO share valuation accuracy tests
│   ├── data/
│   │   └── save_repository_test.dart  # Atomic rotation, corruption fallback tests
│   └── application/
│       └── game_state_provider_test.dart# StateNotifier mutation & action tests
└── specs/
    └── 001-idle-office-tycoon/
        ├── spec.md
        ├── plan.md
        ├── research.md
        ├── data-model.md
        ├── quickstart.md
        ├── contracts/
        └── tasks.md
```

---

## 5. Phased Implementation Roadmap

### Phase 1: Setup & Architecture Scaffolding
- Initialize Flutter project with dependencies (`flame`, `flutter_riverpod`, `hive_flutter`, `flutter_secure_storage`).
- Establish directory structure and linting rules (`flutter_lints`).
- Implement the headless economy simulator skeleton (`bin/simulate_economy.dart`).

### Phase 2: Foundational Domain & Mathematics (Blocking Prerequisites)
- **BigNumber Engine**: Implement `BigNumber` with arbitrary exponent scaling, arithmetic operators, and formatting (Standard, Scientific).
- **Analytical Formulas**: Implement `EconomyCalculator` with geometric series bulk-buy ($x1, x10, x100, \text{Max}$) and department rate math.
- **Persistence Subsystem**: Implement dual-slot atomic file rotation with SHA-256 verification and migration handlers.

### Phase 3: Core Idle Loop & Active Tapping (User Story 1 - MVP)
- Build `GameTicker` simulation loop running at 10 Hz decoupled from UI.
- Implement `Reception` department with active tapping ("Work Hard") generating instant cash.
- Build HUD top-bar displaying dynamic formatted Cash and tap particle prompts.
- Implement upgrade panel deducting cash and applying single/bulk level bumps.

### Phase 4: Multi-Department Expansion & Automation (User Story 2)
- Parse and load `assets/data/departments.json` for 8 departments.
- Implement department unlocking thresholds and milestone multipliers (2x at Lv 10, 25, 50, 100).
- Implement Manager recruitment system automating revenue collection.
- Build Flame isometric office view displaying desks, floors, and worker animations.

### Phase 5: Offline Progression & Time-Tamper Engine (User Story 3)
- Hook app lifecycle events (`AppLifecycleListener`) for automatic state saves on pause/background.
- Implement resume calculation comparing elapsed wall-clock and monotonic uptime against the 8-hour cap.
- Construct the "Welcome Back" popup showing accumulated cash and rewarded ad doubling option.

### Phase 6: Prestige & Shareholder IPO Engine (User Story 4)
- Implement IPO share calculation formula: $\text{Shares} = \lfloor 150 \times \sqrt{C_{\text{lifetime}} / 10^7} \rfloor$.
- Build IPO confirmation modal displaying pending Shares and resulting permanent multiplier.
- Implement soft-reset logic: resets cash and department levels while crediting permanent Shares.
- Build Shareholder Boardroom upgrade tree unlocking permanent corporate perks.

### Phase 7: Engagement, Events & Achievements (User Story 5)
- Implement 7-day progressive daily login streak rewards.
- Implement 30+ achievement tracker awarding Gems upon reaching operational milestones.
- Implement random office event generator (e.g., "Coffee Machine Malfunction", "Angel Investor").

### Phase 8: Ethical Monetization (User Story 6)
- Integrate Google Mobile Ads SDK for 100% opt-in rewarded video ads (offline doubling, 20-min 2x speed boost).
- Integrate `in_app_purchase` for "VIP Founder Pack" (no forced ads, permanent +10% speed) and Gem bundles.
- Implement purchase restoration and entitlement persistence.

### Phase 9: Onboarding, Polish & Launch Readiness (User Story 7)
- Build interactive 3-minute tutorial guiding first tap, first desk upgrade, and first manager hire.
- Add audio effects (taps, level-up chimes) and ambient background music with volume settings.
- Profile and optimize frame rates, achieving a locked 60 FPS on test devices with memory $< 180\text{ MB}$.
