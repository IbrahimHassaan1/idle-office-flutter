# Tasks: Idle Office Tycoon Core Game

**Input**: Design documents from `/specs/001-idle-office-tycoon/`  
**Prerequisites**: [plan.md](file:///c:/Users/ibrah/Downloads/Project%20idle%20office/specs/001-idle-office-tycoon/plan.md), [spec.md](file:///c:/Users/ibrah/Downloads/Project%20idle%20office/specs/001-idle-office-tycoon/spec.md), [research.md](file:///c:/Users/ibrah/Downloads/Project%20idle%20office/specs/001-idle-office-tycoon/research.md), [data-model.md](file:///c:/Users/ibrah/Downloads/Project%20idle%20office/specs/001-idle-office-tycoon/data-model.md), [contracts/](file:///c:/Users/ibrah/Downloads/Project%20idle%20office/specs/001-idle-office-tycoon/contracts/)

## Format: `[ID] [P?] [Story] Description`
- **[P]**: Can run in parallel (different files, no conflicting dependencies)
- **[Story]**: Which user story or phase the task belongs to (e.g. US1, US2, US3)
- Explicit file paths are specified in every task.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project scaffolding, dependency installation, and baseline configuration.

- [X] T001 Initialize Flutter 3.19+ project with portrait orientation lock in `pubspec.yaml` and `lib/main.dart`
- [X] T002 Add primary dependencies (`flame: ^1.18.0`, `flutter_riverpod: ^2.5.1`, `riverpod_annotation: ^2.3.5`, `hive_flutter: ^1.1.0`, `flutter_secure_storage: ^9.0.0`) in `pubspec.yaml`
- [X] T003 [P] Configure strict linting and analysis rules in `analysis_options.yaml`
- [X] T004 [P] Setup asset directory structure (`assets/data/`, `assets/images/`, `assets/audio/`) in `pubspec.yaml`
- [X] T005 [P] Implement headless economy simulation runner in `bin/simulate_economy.dart`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core mathematical and persistence infrastructure that MUST be complete before ANY user story can be implemented.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete and verified.

### 2.1 Core Mathematical Engine (BigNumber)
- [X] T006 Write comprehensive unit tests for `BigNumber` (addition, subtraction, multiplication, division, powers, precision boundary tests at $10^{15}$ and $10^{300}$) in `test/domain/big_number_test.dart`
- [X] T007 Implement arbitrary-precision `BigNumber(mantissa, exponent)` value object with operators in `lib/domain/models/big_number.dart`
- [X] T008 [P] Implement compact number formatters (`1.25K`, `4.50M`, `12.80B`, `3.10T`, scientific) in `lib/core/formatters/number_formatter.dart`

### 2.2 Balance Configuration & Data Sources
- [X] T009 [P] Create initial data-driven JSON balance files (`assets/data/departments.json`, `assets/data/upgrades.json`, `assets/data/prestige.json`)
- [X] T010 Implement local asset balance reader and parser in `lib/data/datasources/balance_local_ds.dart`

### 2.3 Persistence & Integrity Subsystem (Dual-Slot Rotation)
- [X] T011 Write unit tests for atomic dual-slot save rotation and corrupt checksum recovery in `test/data/save_repository_test.dart`
- [X] T012 Implement low-level atomic file writer with SHA-256 hash validation in `lib/data/datasources/save_file_ds.dart`
- [X] T013 Implement `SaveRepository` with automated schema migration pipeline ($V1 \to V2$) in `lib/data/repositories/save_repository.dart`

**Checkpoint**: Foundation ready - BigNumber math verified, dual-slot save integrity tested. User story implementation can now begin.

---

## Phase 3: User Story 1 - Core Idle Generation & Active Tapping (Priority: P1) 🎯 MVP

**Goal**: Deliver the minimal playable loop: Level 1 Reception generates passive income, player taps "Work Hard" for bonus cash, and purchases compounding desk upgrades with exponential scaling.

**Independent Test**: Can be verified headlessly via test runner and interactively on a single screen: passive income ticks up cash, tapping awards instant bonus cash, upgrade button deducts cost and increases income rate.

### Tests for User Story 1
- [ ] T014 [P] [US1] Unit tests for single-level and bulk upgrade formulas in `test/domain/economy_calculator_test.dart`
- [ ] T015 [P] [US1] Unit tests for `GameTicker` passive ticking and tap bonus calculations in `test/application/game_ticker_test.dart`

### Implementation for User Story 1
- [ ] T016 [US1] Implement analytical cost and income formulas in `lib/domain/services/economy_calculator.dart`
- [ ] T017 [US1] Implement `Department` and `DepartmentState` domain models in `lib/domain/models/department.dart`
- [ ] T018 [US1] Implement `GameState` root aggregate model with Cash balance in `lib/domain/models/game_state.dart`
- [ ] T019 [US1] Implement decoupled 10 Hz game simulation loop in `lib/application/game_loop/game_ticker.dart`
- [ ] T020 [US1] Implement Riverpod state notifier for Cash and Reception upgrades in `lib/application/providers/game_state_provider.dart`
- [ ] T021 [P] [US1] Build top HUD displaying formatted Cash and per-second income in `lib/presentation/widgets/hud/top_currency_bar.dart`
- [ ] T022 [P] [US1] Build interactive "Work Hard" tap target with haptic feedback in `lib/presentation/widgets/tap_button.dart`
- [ ] T023 [US1] Build Reception upgrade card with cost display and buy button in `lib/presentation/widgets/upgrade_sheet/department_card.dart`
- [ ] T024 [US1] Assemble MVP gameplay view in `lib/presentation/screens/game_screen.dart`

**Checkpoint**: User Story 1 fully playable and independently testable as a standalone MVP slice.

---

## Phase 4: User Story 2 - Multi-Department Expansion & Manager Automation (Priority: P1)

**Goal**: Expand from 1 desk to 8 departments (Reception, HR, Sales, IT, R&D, Marketing, Finance, Executive), bulk-buy toggles (x1, x10, x100, Max), manager hiring for automation, and Flame 2D isometric rendering.

**Independent Test**: Unlocking new departments starts independent income tracks; hiring a manager automates collection; bulk-buy switches calculate correct batch costs; Flame office view displays animated characters and upgrades.

### Tests for User Story 2
- [ ] T025 [P] [US2] Unit tests for geometric series bulk-buy and Max-buy solvers in `test/domain/bulk_buy_test.dart`
- [ ] T026 [P] [US2] Unit tests for manager automation flags and milestone multipliers in `test/domain/manager_test.dart`

### Implementation for User Story 2
- [ ] T027 [US2] Implement analytical Max-buy and batch cost methods in `lib/domain/services/economy_calculator.dart`
- [ ] T028 [US2] Implement Manager models and automation logic in `lib/domain/models/manager.dart`
- [ ] T029 [US2] Implement bulk-buy mode selector (x1, x10, x100, Max) in `lib/presentation/widgets/bulk_buy_toggle.dart`
- [ ] T030 [US2] Update `assets/data/departments.json` with all 8 department tiers and milestone rewards (2x at Lv 10, 25, 50, 100)
- [ ] T031 [P] [US2] Setup Flame `OfficeGame` canvas component hierarchy in `lib/presentation/flame/office_game.dart`
- [ ] T032 [P] [US2] Build isometric floor and desk sprite renderers in `lib/presentation/flame/components/desk_component.dart`
- [ ] T033 [P] [US2] Build animated worker and manager components in `lib/presentation/flame/components/worker_component.dart`
- [ ] T034 [US2] Implement Department list drawer in `lib/presentation/widgets/upgrade_sheet/department_list_sheet.dart`
- [ ] T035 [US2] Integrate Flame game widget with Flutter HUD overlay in `lib/presentation/screens/game_screen.dart`

**Checkpoint**: Multi-department automation and isometric rendering fully operational.

---

## Phase 5: User Story 3 - Offline Progression & Time-Tamper Engine (Priority: P1)

**Goal**: Calculate accumulated income while the app is closed, cap at 8 hours, show "Welcome Back" popup with ad doubling option, and safeguard against clock manipulation.

**Independent Test**: Simulate app pause and resume with various time deltas ($\Delta t = 10\text{min}, 8\text{hr}, 24\text{hr}, -1\text{hr}$); verify earnings cap at exactly 8 hours, negative deltas clamp to zero, and save file auto-commits on app pause.

### Tests for User Story 3
- [ ] T036 [P] [US3] Unit tests for offline time delta calculation, 8-hour capping, and time-tamper rollback in `test/domain/offline_simulator_test.dart`
- [ ] T037 [P] [US3] Widget tests for "Welcome Back" modal dialog and doubling calculations in `test/presentation/welcome_back_dialog_test.dart`

### Implementation for User Story 3
- [ ] T038 [US3] Implement `OfflineSimulator` service checking monotonic uptime and wall-clock time in `lib/domain/services/offline_simulator.dart`
- [ ] T039 [US3] Implement `AppLifecycleListener` handler in `lib/application/providers/offline_provider.dart` to trigger atomic saves on pause
- [ ] T040 [US3] Calculate accumulated offline revenue upon app resume and generate `OfflineEarningsSummary` in `lib/application/providers/offline_provider.dart`
- [ ] T041 [US3] Build "Welcome Back" modal dialog displaying offline duration, total cash earned, and "Double with Ad" button in `lib/presentation/widgets/modals/welcome_back_dialog.dart`

**Checkpoint**: Offline progression calculation and lifecycle persistence fully verified.

---

## Phase 6: User Story 4 - Prestige System (IPO & Shareholder Engine) (Priority: P1)

**Goal**: Allow players to execute an Initial Public Offering (IPO) reset when reaching $10M+ career cash, granting permanent Shares ($+2\%$ income per share) and unlocking the Shareholder Perk Tree.

**Independent Test**: Verify IPO share preview matches $\lfloor 150 \times \sqrt{C / 10^7} \rfloor$; confirming reset clears cash and department levels while retaining Shares and multipliers; spending Shares unlocks permanent perks.

### Tests for User Story 4
- [ ] T042 [P] [US4] Unit tests for IPO share valuation formula and edge cases in `test/domain/prestige_calculator_test.dart`
- [ ] T043 [P] [US4] StateNotifier tests for soft-reset execution and shareholder perk unlocks in `test/application/prestige_provider_test.dart`

### Implementation for User Story 4
- [ ] T044 [US4] Implement `PrestigeCalculator` and Shareholder perk configurations in `lib/domain/services/prestige_calculator.dart`
- [ ] T045 [US4] Update `GameState` and `PrestigeState` models with lifetime career cash and share tracking in `lib/domain/models/prestige.dart`
- [ ] T046 [US4] Implement IPO reset logic and perk purchase mutations in `lib/application/providers/prestige_provider.dart`
- [ ] T047 [P] [US4] Build IPO confirmation modal with valuation preview and risk/reward breakdown in `lib/presentation/widgets/modals/ipo_confirm_modal.dart`
- [ ] T048 [P] [US4] Build Shareholder Boardroom upgrade tree UI in `lib/presentation/widgets/upgrade_sheet/shareholder_tree_sheet.dart`

**Checkpoint**: Full prestige loop functional with infinite scaling capacity.

---

## Phase 7: User Story 5 - Engagement Features (Daily Rewards, Events, Achievements) (Priority: P2)

**Goal**: Deliver 7-day progressive daily login streaks, 30+ achievement conditions awarding Gems, and random office corporate events with decision branches.

**Independent Test**: Verify streak increments upon daily login and resets on missed days; verify achievement triggers when conditions are met; simulate random event prompts with choices.

### Tests for User Story 5
- [ ] T049 [P] [US5] Unit tests for 7-day login streak progression in `test/domain/daily_reward_test.dart`
- [ ] T050 [P] [US5] Unit tests for achievement condition evaluators in `test/domain/achievement_test.dart`

### Implementation for User Story 5
- [ ] T051 [US5] Create achievement definitions and daily reward data in `assets/data/achievements.json` and `assets/data/events.json`
- [ ] T052 [US5] Implement `AchievementManager` monitoring economy state changes in `lib/domain/services/achievement_service.dart`
- [ ] T053 [US5] Implement `DailyRewardService` with calendar check in `lib/domain/services/daily_reward_service.dart`
- [ ] T054 [US5] Implement random corporate event scheduler in `lib/domain/services/event_scheduler.dart`
- [ ] T055 [P] [US5] Build 7-day Daily Login Reward popup in `lib/presentation/widgets/modals/daily_reward_modal.dart`
- [ ] T056 [P] [US5] Build Achievement showcase screen in `lib/presentation/screens/achievements_screen.dart`
- [ ] T057 [P] [US5] Build Corporate Event choice dialog in `lib/presentation/widgets/modals/event_choice_dialog.dart`

**Checkpoint**: Retention systems (daily rewards, events, achievements) fully active.

---

## Phase 8: User Story 6 - Ethical Monetization (Rewarded Ads & Non-Intrusive IAP) (Priority: P2)

**Goal**: Implement 100% opt-in rewarded video ads (offline doubling, 20-min 2x speed frenzy) and optional IAPs (VIP Founder Pack, Gem packs, purchase restore). Zero forced interstitials in early gameplay.

**Independent Test**: Mock ad server returns reward callback, granting 2x offline cash and temporary boosts; sandbox store purchase sets VIP ad-free flag and restores seamlessly.

### Tests for User Story 6
- [ ] T058 [P] [US6] Unit tests for temporary boost timer stacking and ad multipliers in `test/domain/boost_timer_test.dart`
- [ ] T059 [P] [US6] Integration test for mock IAP purchase and entitlement restoration in `test/data/iap_service_test.dart`

### Implementation for User Story 6
- [ ] T060 [US6] Integrate `google_mobile_ads` SDK wrapper with fallback for offline state in `lib/application/services/ad_service.dart`
- [ ] T061 [US6] Connect rewarded ad callbacks to "Welcome Back" offline doubling in `lib/application/providers/offline_provider.dart`
- [ ] T062 [US6] Implement "Coffee Frenzy" 2x temporary income booster in `lib/application/providers/boost_provider.dart`
- [ ] T063 [US6] Integrate `in_app_purchase` package with Google Play billing in `lib/application/services/iap_service.dart`
- [ ] T064 [US6] Implement non-consumable VIP ad-removal and receipt verification in `lib/application/services/iap_service.dart`
- [ ] T065 [P] [US6] Build in-game Storefront UI with clear pricing and Restore button in `lib/presentation/screens/store_screen.dart`

**Checkpoint**: Monetization live, strictly compliant with ethical principles and store guidelines.

---

## Phase 9: User Story 7 - Onboarding Tutorial, UX & Settings (Priority: P3)

**Goal**: Guide new players through an interactive <3-minute tutorial, build a comfortable portrait layout with one-handed controls, and configure sound, haptics, and notation settings.

**Independent Test**: Clean install displays tutorial spotlight; completing steps enables full UI; settings toggle mute, haptic vibrations, and notation formats instantly.

### Implementation for User Story 7
- [ ] T066 [US7] Implement step-by-step tutorial state machine in `lib/application/providers/tutorial_provider.dart`
- [ ] T067 [US7] Build animated spotlight overlay for initial desk and upgrade taps in `lib/presentation/widgets/tutorial/spotlight_overlay.dart`
- [ ] T068 [P] [US7] Implement sound effects pool and background music manager in `lib/application/services/audio_service.dart`
- [ ] T069 [P] [US7] Build Settings modal with volume sliders, haptic toggles, and notation switcher in `lib/presentation/widgets/modals/settings_modal.dart`
- [ ] T070 [US7] Implement locale and RTL-readiness scaffolding for future Arabic translation in `lib/core/localization/`

**Checkpoint**: First-time user experience polished, responsive, and ergonomic.

---

## Phase 10: Polish, Performance Profiling & Store Release Readiness

**Purpose**: Cross-cutting optimizations, frame budget audits, crash reporting, and store packaging.

- [ ] T071 Profile office diorama with Flutter DevTools, ensuring $\le 16.6\text{ms}$ frame time (60 FPS) on mid-range Android device
- [ ] T072 Audit cold-start launch time, optimizing initialization order to boot under 3.5 seconds
- [ ] T073 Integrate Firebase Crashlytics and anonymous performance telemetry in `lib/main.dart`
- [ ] T074 Execute economy simulator test suite verifying 45–90 minute first-prestige pacing in `bin/simulate_economy.dart`
- [ ] T075 Verify Android App Bundle (AAB) size is under 30 MB with ProGuard/R8 obfuscation enabled
- [ ] T076 Run end-to-end automated smoke tests across all user stories in `test/e2e/game_flow_test.dart`

---

## Dependencies & Execution Order

```mermaid
graph TD
    P1[Phase 1: Setup] --> P2[Phase 2: Foundational Math & Save]
    P2 --> US1[Phase 3: US1 - Core Idle & Tap MVP]
    US1 --> US2[Phase 4: US2 - Departments & Managers]
    US1 --> US3[Phase 5: US3 - Offline Progression]
    US2 --> US4[Phase 6: US4 - Prestige IPO Engine]
    US3 --> US4
    US2 --> US5[Phase 7: US5 - Events & Achievements]
    US3 --> US6[Phase 8: US6 - Rewarded Ads & IAP]
    US4 --> US7[Phase 9: US7 - Tutorial & Settings]
    US5 --> P10[Phase 10: Release Readiness]
    US6 --> P10
    US7 --> P10
```

---

## Implementation Strategy: MVP to Release

1. **MVP Milestone (End of Phase 3)**:
   - Single-desk Reception running at 60 FPS.
   - Tap "Work Hard" for cash.
   - Compounding desk upgrades with BigNumber math.
   - Dual-slot atomic save verified.
2. **Vertical Slice Milestone (End of Phase 6)**:
   - 3 to 8 departments unlocked with Manager automation.
   - 8-hour offline calculation with Welcome Back popup.
   - First prestige (IPO) achieved at ~60 minutes of play.
3. **Alpha Milestone (End of Phase 7)**:
   - Full 8 departments, daily streak rewards, 30+ achievements, random corporate events.
4. **Beta & Store Release (End of Phase 10)**:
   - AdMob rewarded ads + VIP IAP with receipt validation.
   - Complete tutorial, audio, haptics, and 60 FPS verified on target devices.
