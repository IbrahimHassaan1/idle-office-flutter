# Developer Quickstart & Verification Guide: Idle Office Tycoon

**Feature**: `001-idle-office-tycoon`  
**Date**: 2026-10-17

---

## 1. Prerequisites

- **Flutter SDK**: 3.19.0 or newer (`flutter --version`)
- **Dart SDK**: 3.3.0 or newer
- **Android Studio / Android SDK**: API Level 34 (compileSdk 34, minSdk 26)
- **Visual Studio Code / Antigravity IDE**: Flutter & Dart extensions installed

---

## 2. Environment Setup

```bash
# Clone/Open repository root
cd "c:/Users/ibrah/Downloads/Project idle office"

# Fetch project dependencies
flutter pub get

# Generate code artifacts (Riverpod code-gen, json_serializable)
dart run build_runner build --delete-conflicting-outputs
```

---

## 3. Running Deterministic Headless Tests (Test-First)

The domain calculators and persistence routines contain zero Flutter UI dependencies and execute in headless CLI mode within seconds:

```bash
# Run all unit tests
flutter test

# Run BigNumber precision & overflow edge-case tests
flutter test test/domain/big_number_test.dart

# Run analytical bulk-buy & economy formula tests
flutter test test/domain/economy_calculator_test.dart

# Run atomic dual-slot save & corruption recovery tests
flutter test test/data/save_repository_test.dart
```

---

## 4. Running the Economy Balance Simulator

Before locking department multipliers or milestone values, run the headless economy balance simulator script to verify pacing (e.g. 45–90 min to first prestige):

```bash
dart run bin/simulate_economy.dart --strategy=active_optimal --target-cash=10000000
```

**Expected Output**:
```text
=== Idle Office Tycoon Economy Simulation ===
Strategy: Active Optimal (tap frequency: 3 taps/sec during active windows)
Milestone 1 (Reception Lv 10): 00:01:14
Milestone 2 (Unlock Sales):    00:04:30
Milestone 3 (Hire Manager 1):  00:07:45
Milestone 4 (Unlock IT Dept):  00:18:20
Milestone 5 (First IPO Ready): 00:54:12 (Target: 45-90 min) -> PASSED
```

---

## 5. Running the Application on Android & Emulators

```bash
# Launch on connected Android device or emulator with frame profiling
flutter run --profile

# Open Flutter DevTools for Performance & 60 FPS profiling
dart devtools
```
