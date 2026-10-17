# Technical Research & Architecture Decisions: Idle Office Tycoon

**Feature**: `001-idle-office-tycoon`  
**Date**: 2026-10-17  
**Status**: Completed & Approved

---

## 1. Engine & Visual Rendering Strategy

### Context & Challenge
Idle Office Tycoon requires an interactive, isometric 2D office diorama that displays animated characters (receptionist, engineers, managers), interactive furniture, desk upgrades, and floating currency text, while sustaining an unwavering 60 FPS on mid-range Android devices (e.g., 3 GB RAM, Android 10+).

### Evaluated Alternatives
1. **Pure Flutter Widget Tree (`CustomPaint` / `AnimatedBuilder`)**:
   - *Pros*: Native Flutter layout, minimal dependency overhead, easy accessibility.
   - *Cons*: Rebuilding large widget trees for hundreds of animated sprites causes GC churn and dropped frames on lower-end devices.
2. **Flame Game Engine (`flame: ^1.18.0`)**:
   - *Pros*: Dedicated game loop (`update(dt)`, `render(canvas)`), high-performance SpriteBatching, CameraComponent with zoom/pan, built-in particle systems for coins/confetti, native integration with Flutter via `GameWidget`.
   - *Cons*: Slight increase in initial package size (~4–6 MB).
3. **Unity / Unreal Engine**:
   - *Pros*: Comprehensive 3D/2D tooling.
   - *Cons*: Bloated APK size (>120 MB), heavy battery drain, long startup times (6–10s), violates NFR-01 and NFR-03.

### Decision
**Adopt Flutter 3.x with Flame Engine for the office viewport, overlaid with native Flutter UI widgets.**
- **Architecture**: The game scene runs inside a Flame `GameWidget`. The main HUD (currencies, top bar, bottom navigation, upgrade sheets, modal dialogs) is rendered with native Flutter widgets overlaying the Flame canvas.
- **Flame Component Hierarchy**:
  - `OfficeWorld` (extends `World`): Contains floor isometric tiles, desk sprites, worker components with sprite animations.
  - `FloatingTextManager`: Handles high-efficiency canvas text pooling for tap feedback without Flutter widget re-renders.
  - `CameraComponent`: Provides clamped panning and pinching across multiple unlocked floors.

---

## 2. Big Number Representation & Mathematical Precision

### Context & Challenge
Idle and incremental games generate currency scaling exponentially: $10^3$ (Thousands), $10^6$ (Millions), up to $10^{60}$ and beyond. Standard IEEE-754 64-bit floating point numbers (`double`) lose integer precision beyond $9 \times 10^{15}$ (`2^53 - 1`) and overflow to `Infinity` at $1.79 \times 10^{308}$.

### Alternatives Considered
1. **Standard `double`**:
   - *Decision*: Rejected. Precision loss causes upgrade cost subtractions to fail (e.g., $10^{16} + 1 = 10^{16}$) and leads to progression bugs.
2. **Arbitrary-precision BigInt (`dart:core`)**:
   - *Decision*: Viable for integers, but computational cost of division and exponential scaling during frame ticks creates CPU bottlenecks.
3. **Mantissa-Exponent Pair (`BigNumber(double mantissa, int exponent)`)**:
   - *Decision*: **Selected**.
   - Structure: Normalized such that $1.0 \le \text{mantissa} < 10.0$ and $\text{exponent} \in \mathbb{Z}$.
   - Operations: Fast $O(1)$ addition, subtraction, multiplication, and power functions.
   - Serialization: Serializes compactly as JSON string `"{mantissa}e{exponent}"` (e.g. `"1.25e12"`).
   - Formatting: Easily converts to both engineering/alphabet notation (K, M, B, T, aa, ab...) and scientific notation ($1.25 \times 10^{12}$).

---

## 3. State Management & Architectural Decoupling

### Decision: Riverpod (`flutter_riverpod: ^2.5.0` + code generation)
- Pure separation of concerns:
  - **Simulation Loop (Domain)**: A detached, testable ticker class (`GameLoopService`) that can run headless in unit tests without Flutter context.
  - **State Notifiers (Application)**: Riverpod `Notifier` classes exposing immutable state records (`GameState`, `DepartmentState`, `PrestigeState`).
  - **Presentation**: Flutter widgets consume Riverpod providers via `ConsumerWidget` with fine-grained selectors (`select((s) => s.cash)`), preventing unnecessary UI rebuilds when unrelated state updates.

---

## 4. Local Persistence, Atomic Dual-Slot Writes & Migrations

### Context & Challenge
NFR-04 and Principle III mandate zero save loss on application crashes, sudden battery death, or OS process kills.

### Implementation Blueprint
- **Storage Engine**: `hive_flutter: ^1.1.0` (or `isar: ^3.1.0`) for fast binary/JSON document storage.
- **Dual-Slot File Rotation Protocol**:
  1. Prepare new save state payload with incremented `saveVersion`, `sequenceNumber`, and `timestamp`.
  2. Compute SHA-256 integrity hash over the payload.
  3. Write payload to temporary file: `save_temp.dat`.
  4. Flush buffer to physical storage.
  5. Atomically rename existing `save_active.dat` to `save_backup.dat`.
  6. Atomically rename `save_temp.dat` to `save_active.dat`.
  7. On cold boot: Read `save_active.dat` and verify checksum. If corrupt, automatically fall back to `save_backup.dat`.
- **Schema Migration Pipeline**:
  - Save schema carries `schemaVersion` (e.g., `1`).
  - Migrator registry executes incremental migrations: $V1 \to V2 \to V3$ before hydrating domain models.

---

## 5. Offline Earnings Simulation & Time-Tamper Protection

### Challenge
Mobile players frequently attempt "time-cheating" (advancing the device clock in system settings to claim massive offline gains). Conversely, players traveling across time zones or returning from offline flights must not be penalized.

### Resolution
- **Monotonic Clock Anchoring**:
  - At every active save, record two timestamps:
    1. Wall-clock UTC: `DateTime.now().toUtc().millisecondsSinceEpoch`.
    2. Monotonic System Elapsed Realtime: `elapsedRealtimeMs` (via platform channel from Android `SystemClock.elapsedRealtime()`).
- **Calculation on Resume**:
  - On app launch, query fresh monotonic uptime. If the boot count is identical, verify elapsed device uptime against wall-clock delta.
  - If network is accessible, query NTP server / Firebase ServerValue.timestamp for authoritative delta check.
  - If a player rolls their device clock backward ($\Delta t < 0$), clamp $\Delta t = 0$; do not penalize or wipe progress.
  - Cap maximum calculated offline duration to `offlineCapSeconds` (default: 8 hours = 28,800 seconds).

---

## 6. Data-Driven Economy Architecture

### Blueprint
All economic constants are segregated into immutable JSON files within `assets/data/`:
1. `departments.json`:
   - Department definitions, base costs, cost growth exponents ($r \approx 1.07$ to $1.15$), base income rates, manager hire costs.
2. `upgrades.json`:
   - Global office upgrades (e.g., Ergonomic Chairs, Fast Wi-Fi, Espresso Bar) with tier requirements and multiplier bonuses.
3. `prestige.json`:
   - Share calculation formula parameters: $\text{Shares} = \left\lfloor 150 \times \sqrt{\frac{\text{LifetimeCash}}{10^7}} \right\rfloor$.
   - Shareholder upgrade tree nodes and costs.
4. `events.json`:
   - Dynamic corporate events, trigger probabilities, choice options, and risk/reward modifiers.

---

## 7. Performance Budget & Rendering Benchmarks

| Metric | Target | Measurement Strategy |
|---|---|---|
| **Frame Rate** | 60 FPS (Frame time $\le 16.6\text{ms}$) | Flutter DevTools Performance overlay; zero jank frames during active particle bursts. |
| **Cold Start** | $< 4.0\text{ seconds}$ | Measured from app icon tap to interactive Reception desk render. |
| **Memory Footprint** | $< 180\text{ MB RAM}$ | Measured on Android Profiler in prolonged 30-minute play test. |
| **Battery Consumption** | $< 4\%\text{ per 30 min}$ | Measured on physical mid-range test device (e.g., Pixel 4a / Galaxy A52). |
| **Binary Footprint** | $< 45\text{ MB APK} / < 25\text{ MB AAB}$ | Release build with ProGuard/R8 tree-shaking and WebP asset compression. |
