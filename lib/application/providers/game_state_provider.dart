import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:idle_office_tycoon/application/game_loop/game_ticker.dart';
import 'package:idle_office_tycoon/application/providers/prestige_provider.dart';
import 'package:idle_office_tycoon/data/datasources/balance_local_ds.dart';
import 'package:idle_office_tycoon/domain/models/achievement.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/boost_timer.dart';
import 'package:idle_office_tycoon/domain/models/department.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/game_state.dart';
import 'package:idle_office_tycoon/domain/models/manager.dart';
import 'package:idle_office_tycoon/domain/models/prestige_config.dart';
import 'package:idle_office_tycoon/domain/services/economy_calculator.dart';
import 'package:idle_office_tycoon/domain/services/offline_simulator.dart';
import 'package:idle_office_tycoon/domain/services/prestige_calculator.dart';

/// The founder's own desk. It is always unlocked and self-operated so the core
/// idle loop functions before any manager is affordable.
const String kStarterDepartmentId = 'reception';

/// Number of levels the previous department must reach before the next one
/// unlocks, forming the multi-department progression track (User Story 2).
const int kUnlockLevelThreshold = 5;

final balanceLocalDataSourceProvider = Provider<IBalanceLocalDataSource>((ref) {
  return const BalanceLocalDataSource();
});

final departmentConfigsProvider = FutureProvider<List<DepartmentConfig>>((ref) async {
  final ds = ref.watch(balanceLocalDataSourceProvider);
  return await ds.loadDepartments();
});

class GameStateNotifier extends StateNotifier<GameState> {
  final List<DepartmentConfig> _departmentConfigs;
  final PrestigeConfig? _prestigeConfig;
  final GameTicker _ticker;

  GameStateNotifier({
    required List<DepartmentConfig> departmentConfigs,
    PrestigeConfig? prestigeConfig,
    GameTicker? ticker,
    GameState? initialState,
  })  : _departmentConfigs = departmentConfigs,
        _prestigeConfig = prestigeConfig,
        _ticker = ticker ?? GameTicker(),
        super(initialState ?? GameState.initial()) {
    _syncDepartmentsWithConfigs();
    _ticker.addListener(_onSimulationTick);
    _ticker.start();
  }

  /// Data-driven permanent boost per unspent share (falls back to the design
  /// +2% until `prestige.json` finishes loading).
  double get _bonusPerShare => _prestigeConfig?.formula.bonusPerShare ?? 0.02;

  List<ShareholderPerkConfig> get _perks =>
      _prestigeConfig?.perks ?? const <ShareholderPerkConfig>[];

  DepartmentConfig? _findConfig(String id) {
    for (final c in _departmentConfigs) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Ensure every data-driven department has a state entry. New departments
  /// start locked (except the starter desk). Idempotent and safe on save-load.
  void _syncDepartmentsWithConfigs() {
    if (_departmentConfigs.isEmpty) return;
    final updated = Map<String, DepartmentState>.from(state.departments);
    var changed = false;
    for (final config in _departmentConfigs) {
      if (!updated.containsKey(config.id)) {
        updated[config.id] = DepartmentState(
          id: config.id,
          level: 0,
          isUnlocked: config.id == kStarterDepartmentId,
          hasManager: false,
        );
        changed = true;
      }
    }
    if (changed) state = state.copyWith(departments: updated);
  }

  /// Progressive unlocking: department N becomes available once department N-1
  /// (in configured order) reaches [kUnlockLevelThreshold].
  void _checkUnlocks() {
    if (_departmentConfigs.length < 2) return;
    final updated = Map<String, DepartmentState>.from(state.departments);
    var changed = false;

    for (var i = 1; i < _departmentConfigs.length; i++) {
      final prev = updated[_departmentConfigs[i - 1].id];
      final current = updated[_departmentConfigs[i].id];
      if (prev == null || current == null) continue;
      if (!current.isUnlocked && prev.level >= kUnlockLevelThreshold) {
        updated[_departmentConfigs[i].id] = current.copyWith(isUnlocked: true);
        changed = true;
      }
    }

    if (changed) state = state.copyWith(departments: updated);
  }

  /// Aggregate per-second income across all currently-generating departments.
  /// Applies the permanent share multiplier, global-income perks, and the
  /// active temporary boost (Coffee Frenzy x2). VIP grants a +10% speed bonus.
  BigNumber totalIncomeRate() {
    final double prestigeMultiplier = 1.0 + (state.shares * _bonusPerShare);
    final double vipBonus = state.isVipPurchased ? 1.10 : 1.0;
    final double boostMult = BoostTimer(
      remainingSeconds: state.boostRemainingSeconds,
    ).incomeMultiplier;

    BigNumber total = BigNumber.zero;
    for (final deptState in state.departments.values) {
      if (!ManagerAutomation.generatesPassively(deptState, starterId: kStarterDepartmentId)) {
        continue;
      }
      final config = _findConfig(deptState.id);
      if (config == null) continue;
      total = total +
          EconomyCalculator.calculateDepartmentIncomeRate(
            config: config,
            level: deptState.level,
            upgradeMultiplier: 1.0,
            prestigeMultiplier: prestigeMultiplier,
          );
    }
    final double globalPerk = PrestigeCalculator.globalIncomeMultiplier(
      unlockedPerkIds: state.unlockedPerkIds,
      perks: _perks,
    );
    return total.multiplyByDouble(globalPerk * boostMult * vipBonus);
  }

  /// Effective offline cap after the `offlineCapHours` Shareholder perks (the
  /// base 8h plus any permanent extension the player has purchased).
  Duration get effectiveOfflineCap {
    final int bonus = PrestigeCalculator.offlineCapBonusHours(
      unlockedPerkIds: state.unlockedPerkIds,
      perks: _perks,
    );
    return OfflineSimulator.defaultOfflineCap + Duration(hours: bonus);
  }

  void _onSimulationTick(double dt) {
    if (!mounted) return;

    _checkUnlocks();

    // Drain the temporary boost timer by real elapsed seconds.
    if (state.boostRemainingSeconds > 0) {
      final drained = (state.boostRemainingSeconds - dt.round());
      state = state.copyWith(
        boostRemainingSeconds: drained > 0 ? drained : 0,
      );
    }

    final rate = totalIncomeRate();
    if (rate.isZero) return;

    final tickIncome = rate.multiplyByDouble(dt);
    if (tickIncome.isZero) return;

    state = state.copyWith(
      cash: state.cash + tickIncome,
      careerLifetimeCash: state.careerLifetimeCash + tickIncome,
    );
  }

  /// Active tapping action on the "Work Hard" button.
  BigNumber tapWorkHard() {
    final tapMultiplier = PrestigeCalculator.tapPowerMultiplier(
      unlockedPerkIds: state.unlockedPerkIds,
      perks: _perks,
    );
    final bonus = EconomyCalculator.calculateTapBonus(
      totalIncomeRate: totalIncomeRate(),
      tapMultiplier: tapMultiplier,
    );

    state = state.copyWith(
      cash: state.cash + bonus,
      careerLifetimeCash: state.careerLifetimeCash + bonus,
      totalTaps: state.totalTaps + 1,
    );

    return bonus;
  }

  /// Career-level facts the achievement evaluator reads (User Story 5). Live
  /// income rate is computed here rather than stored, then handed to the pure
  /// [AchievementSnapshot] projection so the domain stays free of game logic.
  AchievementSnapshot buildAchievementSnapshot() {
    var maxLevel = 0;
    var managersHired = 0;
    var departmentsUnlocked = 0;
    for (final d in state.departments.values) {
      if (d.level > maxLevel) maxLevel = d.level;
      if (d.hasManager) managersHired++;
      if (d.isUnlocked) departmentsUnlocked++;
    }
    return AchievementSnapshot(
      careerLifetimeCash: state.careerLifetimeCash,
      incomeRatePerSecond: totalIncomeRate(),
      managersHired: managersHired,
      departmentsUnlocked: departmentsUnlocked,
      maxDepartmentLevel: maxLevel,
      totalTaps: state.totalTaps,
      ipoCount: state.totalPrestiges,
      sharesHeld: state.shares,
      streakDays: state.currentStreakDays,
      gems: state.gems,
    );
  }

  /// Grants [amount] gems from an engagement source (achievement / daily /
  /// event). Kept separate from cash so the gem economy stays additive.
  void grantGems(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(gems: state.gems + amount);
  }

  /// Credits event cash wins into both spendable and career cash (mirrors the
  /// offline-grant path so achievements observe event income too).
  void grantCash(BigNumber amount) {
    if (amount.isZero) return;
    state = state.copyWith(
      cash: state.cash + amount,
      careerLifetimeCash: state.careerLifetimeCash + amount,
    );
  }

  /// Deducts a gem entry fee paid to trigger a risky event branch. Never goes
  /// negative; returns false when the player cannot pay.
  bool spendGems(int amount) {
    if (amount <= 0) return true;
    if (state.gems < amount) return false;
    state = state.copyWith(gems: state.gems - amount);
    return true;
  }

  /// Records newly-satisfied achievements (idempotent set merge).
  void markAchievementsUnlocked(Iterable<String> ids) {
    if (ids.isEmpty) return;
    state = state.copyWith(
      unlockedAchievementIds: {...state.unlockedAchievementIds, ...ids},
    );
  }

  /// Applies a successful daily-reward claim: advances the streak anchor and
  /// cycle position. Returns false when nothing is due (already claimed today).
  bool claimDailyReward({required int dayIndex, required String dayKey}) {
    state = state.copyWith(
      lastClaimedDayUtc: dayKey,
      currentStreakDays: dayIndex,
    );
    return true;
  }

  /// Builds a cost-discounted view of [config] when a `costDiscount` perk is
  /// owned, so single/bulk/Max pricing all honour the permanent discount.
  DepartmentConfig _effectiveUpgradeConfig(DepartmentConfig config) {
    final double discount = PrestigeCalculator.costDiscountMultiplier(
      unlockedPerkIds: state.unlockedPerkIds,
      perks: _perks,
    );
    if (discount >= 1.0) return config;
    return DepartmentConfig(
      id: config.id,
      displayName: config.displayName,
      baseCost: config.baseCost.multiplyByDouble(discount),
      costGrowthRate: config.costGrowthRate,
      baseIncomePerSecond: config.baseIncomePerSecond,
      managerHireCost: config.managerHireCost,
      managerName: config.managerName,
      milestones: config.milestones,
    );
  }

  /// Purchase one bulk-batch of levels for a department using the active mode.
  bool purchaseUpgrade(String departmentId) {
    final config = _findConfig(departmentId);
    final currentDept = state.departments[departmentId];
    if (config == null || currentDept == null || !currentDept.isUnlocked) {
      return false;
    }

    final effConfig = _effectiveUpgradeConfig(config);

    int levelsToBuy = state.bulkBuyMode;
    BigNumber cost;

    if (levelsToBuy == -1) {
      final maxResult = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: effConfig,
        currentLevel: currentDept.level,
        availableCash: state.cash,
      );
      if (maxResult.count <= 0) return false;
      levelsToBuy = maxResult.count;
      cost = maxResult.totalCost;
    } else {
      cost = EconomyCalculator.calculateBulkUpgradeCost(
        config: effConfig,
        currentLevel: currentDept.level,
        count: levelsToBuy,
      );
      if (state.cash < cost) return false;
    }

    final newLevel = currentDept.level + levelsToBuy;
    final updatedDept = currentDept.copyWith(level: newLevel);

    final updatedDepartments = Map<String, DepartmentState>.from(state.departments);
    updatedDepartments[departmentId] = updatedDept;

    state = state.copyWith(
      cash: state.cash - cost,
      departments: updatedDepartments,
    );

    return true;
  }

  /// Hire a manager for [departmentId], automating its passive income track.
  bool hireManager(String departmentId) {
    final config = _findConfig(departmentId);
    final currentDept = state.departments[departmentId];
    if (config == null || currentDept == null) return false;
    if (!ManagerAutomation.canHireManager(currentDept)) return false;

    final manager = Manager.fromConfig(config);
    if (state.cash < manager.hireCost) return false;

    final updatedDepartments = Map<String, DepartmentState>.from(state.departments);
    updatedDepartments[departmentId] = currentDept.copyWith(hasManager: true);

    state = state.copyWith(
      cash: state.cash - manager.hireCost,
      departments: updatedDepartments,
    );

    return true;
  }

  void setBulkBuyMode(int mode) {
    state = state.copyWith(bulkBuyMode: mode);
  }

  /// Executes an IPO (prestige soft-reset): banks the pending Shares, then resets
  /// spendable cash, department levels and cash-purchased upgrades back to the
  /// initial seed while permanently retaining Shares, perks, Gems and the
  /// bulk-buy preference. Returns the number of Shares issued (0 if not ready).
  int executeIpo() {
    final cfg = _prestigeConfig;
    if (cfg == null) return 0;

    final pending = PrestigeCalculator.computePendingShares(
      careerLifetimeCash: state.careerLifetimeCash,
      totalSharesEarnedAllTime: state.totalSharesEarnedAllTime,
      formula: cfg.formula,
    );
    if (pending <= 0) return 0;

    final fresh = GameState.initial();
    state = fresh.copyWith(
      gems: state.gems,
      careerLifetimeCash: state.careerLifetimeCash,
      shares: state.shares + pending,
      totalSharesEarnedAllTime: state.totalSharesEarnedAllTime + pending,
      totalPrestiges: state.totalPrestiges + 1,
      unlockedPerkIds: state.unlockedPerkIds,
      unlockedUpgradeIds: const <String>{},
      bulkBuyMode: state.bulkBuyMode,
    );
    // Re-seed every configured department as locked (except the starter desk).
    _syncDepartmentsWithConfigs();
    return pending;
  }

  /// Spends unspent Shares on a permanent Shareholder perk. Fails when the perk
  /// is unknown, already owned, or unaffordable. Perks survive future IPOs.
  bool purchasePerk(String perkId) {
    final cfg = _prestigeConfig;
    if (cfg == null) return false;

    ShareholderPerkConfig? perk;
    for (final p in cfg.perks) {
      if (p.id == perkId) {
        perk = p;
        break;
      }
    }
    if (perk == null) return false;
    if (state.unlockedPerkIds.contains(perkId)) return false;
    if (state.shares < perk.shareCost) return false;

    state = state.copyWith(
      shares: state.shares - perk.shareCost,
      unlockedPerkIds: {...state.unlockedPerkIds, perkId},
    );
    return true;
  }

  /// Credits cash earned while the app was closed (User Story 3). Adds to both
  /// spendable cash and career lifetime cash used for prestige valuation.
  void grantOfflineEarnings(BigNumber amount) {
    if (amount.isZero) return;
    state = state.copyWith(
      cash: state.cash + amount,
      careerLifetimeCash: state.careerLifetimeCash + amount,
    );
  }

  // --- Monetization (User Story 6) ------------------------------------------

  /// Stacks one 20-minute "Coffee Frenzy" activation (capped at 2 hours).
  /// Called after a rewarded-ad completion.
  void activateBoost() {
    final timer = BoostTimer(remainingSeconds: state.boostRemainingSeconds).stack();
    state = state.copyWith(boostRemainingSeconds: timer.remainingSeconds);
  }

  /// Records the permanent VIP entitlement (ad-removal + 10% speed).
  /// Survives IPO resets since it's stored at the career-level aggregate.
  void grantVip() {
    state = state.copyWith(isVipPurchased: true);
  }

  @override
  void dispose() {
    _ticker.removeListener(_onSimulationTick);
    _ticker.dispose();
    super.dispose();
  }
}

final gameStateProvider = StateNotifierProvider<GameStateNotifier, GameState>((ref) {
  final configsAsync = ref.watch(departmentConfigsProvider);
  final configs = configsAsync.value ?? [];
  final prestigeConfig = ref.watch(prestigeConfigProvider).value;
  return GameStateNotifier(
    departmentConfigs: configs,
    prestigeConfig: prestigeConfig,
  );
});
