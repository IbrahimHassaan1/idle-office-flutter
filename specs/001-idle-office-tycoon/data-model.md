# Data Model & Mathematical Foundations: Idle Office Tycoon

**Feature**: `001-idle-office-tycoon`  
**Date**: 2026-10-17  
**Status**: Ready for Implementation

---

## 1. Domain Entities & Value Objects

### 1.1 BigNumber (Value Object)
Enforces arbitrary-range precision without double-overflow limitations.
```dart
class BigNumber implements Comparable<BigNumber> {
  final double mantissa; // 1.0 <= mantissa < 10.0 (or 0.0)
  final int exponent;    // Integer power of 10

  const BigNumber(this.mantissa, this.exponent);

  static const BigNumber zero = BigNumber(0.0, 0);
  static const BigNumber one = BigNumber(1.0, 0);

  // Arithmetic
  BigNumber operator +(BigNumber other);
  BigNumber operator -(BigNumber other);
  BigNumber operator *(BigNumber other);
  BigNumber operator /(BigNumber other);
  BigNumber pow(num exponent);

  // Comparisons
  bool operator <(BigNumber other);
  bool operator <=(BigNumber other);
  bool operator >(BigNumber other);
  bool operator >=(BigNumber other);

  // Serialization & Formatting
  String toJson() => '${mantissa}e$exponent';
  factory BigNumber.fromJson(String json);
  String toCompactString({NotationStyle style = NotationStyle.standard}); 
  // e.g. "1.25M", "450.00B", "1.25e24"
}
```

---

### 1.2 Department & Automation Models

```dart
enum DepartmentId {
  reception,
  humanResources,
  sales,
  informationTech,
  researchDevelopment,
  marketing,
  finance,
  executiveSuite,
}

class DepartmentConfig {
  final DepartmentId id;
  final String displayName;
  final BigNumber baseCost;
  final double costGrowthRate; // e.g., 1.07 for early, 1.15 for late
  final BigNumber baseIncomePerSecond;
  final BigNumber managerHireCost;
  final List<MilestoneConfig> milestones; // lv 10 (2x), 25 (2x), 50 (3x), 100 (5x)...

  const DepartmentConfig({...});
}

class DepartmentState {
  final DepartmentId id;
  final int level;
  final bool isUnlocked;
  final bool hasManager;
  final int currentMilestoneIndex;

  const DepartmentState({
    required this.id,
    this.level = 0,
    this.isUnlocked = false,
    this.hasManager = false,
    this.currentMilestoneIndex = 0,
  });

  DepartmentState copyWith({...});
}
```

---

### 1.3 Upgrade & Manager Models

```dart
class UpgradeConfig {
  final String id;
  final String title;
  final String description;
  final DepartmentId? targetDepartmentId; // null = global multiplier
  final BigNumber cost;
  final double multiplierBonus; // e.g. 2.0 = 2x income
  final int requiredDepartmentLevel;

  const UpgradeConfig({...});
}

class UpgradeState {
  final String upgradeId;
  final bool isPurchased;

  const UpgradeState({required this.upgradeId, this.isPurchased = false});
}
```

---

### 1.4 Prestige (IPO) & Shareholder Tree

```dart
class ShareholderPerkConfig {
  final String perkId;
  final String title;
  final String description;
  final int shareCost;
  final PerkEffectType effectType; // globalIncome, tapPower, offlineCapHours, costDiscount
  final double effectValue;

  const ShareholderPerkConfig({...});
}

class PrestigeState {
  final BigNumber careerLifetimeCash;
  final int currentShares;
  final int totalSharesEarnedAllTime;
  final int totalIpoCount;
  final Set<String> unlockedPerkIds;

  const PrestigeState({
    required this.careerLifetimeCash,
    this.currentShares = 0,
    this.totalSharesEarnedAllTime = 0,
    this.totalIpoCount = 0,
    this.unlockedPerkIds = const {},
  });

  // Each unspent Share grants +2% permanent income boost
  double get passiveMultiplier => 1.0 + (currentShares * 0.02);
}
```

---

### 1.5 Offline Progression Model

```dart
class OfflineEarningsSummary {
  final Duration elapsedDuration;
  final Duration cappedDuration;
  final BigNumber baseEarnedCash;
  final double multiplier;
  final BigNumber finalEarnedCash;
  final bool isDoubledByRewardedAd;

  const OfflineEarningsSummary({
    required this.elapsedDuration,
    required this.cappedDuration,
    required this.baseEarnedCash,
    required this.multiplier,
    required this.finalEarnedCash,
    this.isDoubledByRewardedAd = false,
  });
}
```

---

### 1.6 Persistence Envelope & Save Schema

```dart
class SaveFileEnvelope {
  final int schemaVersion;        // e.g., 1
  final int sequenceNumber;       // Monotonically increasing save counter
  final int savedAtUtcMs;         // UTC Milliseconds
  final int deviceUptimeMs;       // Monotonic device uptime check
  final String checksumSha256;    // Payload integrity hash
  final Map<String, dynamic> data;// Full serialized GameState

  const SaveFileEnvelope({...});
}
```

---

## 2. Core Economic Formulas

### 2.1 Department Income Rate Formula
For a given department $d$:
$$\text{Rate}_d = \text{BaseIncome}_d \times \text{Level}_d \times \left( \prod_{m \le M_d} \text{MilestoneMult}_m \right) \times \left( \prod_{u \in \text{PurchasedUpgrades}_d} \text{UpgradeMult}_u \right) \times \text{PrestigeMultiplier} \times \text{TemporaryBoost}$$

### 2.2 Department Upgrade Cost Formula (Single Level)
$$\text{Cost}_d(L) = \text{BaseCost}_d \times (\text{CostGrowthRate}_d)^L$$

### 2.3 Bulk-Buy Formula (Analytical Geometric Series)
To buy $k$ levels starting from level $L$:
$$\text{TotalCost}(L, k) = \text{BaseCost}_d \times r^L \times \left( \frac{r^k - 1}{r - 1} \right)$$
where $r = \text{CostGrowthRate}_d$.

### 2.4 Max-Buy Calculation
Given available player cash $C$:
$$k_{\text{max}} = \left\lfloor \frac{\ln\left( 1 + \frac{C \times (r - 1)}{\text{BaseCost}_d \times r^L} \right)}{\ln(r)} \right\rfloor$$
If $k_{\text{max}} < 1$, the player cannot afford an upgrade.

### 2.5 Prestige Share Formula (IPO Valuation)
Given career lifetime cash $C_{\text{lifetime}}$:
$$\text{PendingShares} = \max\left(0, \left\lfloor 150 \times \sqrt{\frac{C_{\text{lifetime}}}{10^7}} \right\rfloor - \text{TotalSharesEarnedAllTime}\right)$$
- First IPO threshold: $C_{\text{lifetime}} \ge \$10,000,000 \implies \approx 150 \text{ Shares}$.
- Time to reach first threshold: 45 to 90 minutes of active and idle progression.

---

## 3. State Transition Life Cycle

```mermaid
stateDiagram-v2
    [*] --> Bootstrapping
    Bootstrapping --> LoadLocalSave : Verify Integrity Checksum
    LoadLocalSave --> RecoverBackup : Checksum Mismatch
    RecoverBackup --> CalculateOffline : Load Backup Slot
    LoadLocalSave --> CalculateOffline : Valid Checksum

    CalculateOffline --> ActiveGameplay : Display "Welcome Back" Modal
    
    state ActiveGameplay {
        [*] --> IdleTicking
        IdleTicking --> TapBonus : Player Tap
        IdleTicking --> PurchaseUpgrade : Spend Cash
        IdleTicking --> UnlockDepartment : Level Milestone
        IdleTicking --> RandomEvent : Timer Trigger
    }

    ActiveGameplay --> SaveCycle : Every 30s / App Pause
    SaveCycle --> ActiveGameplay : Atomic Write Complete

    ActiveGameplay --> IPOPrestige : Player Confirms IPO
    IPOPrestige --> ActiveGameplay : Reset Soft State & Grant Shares
```
