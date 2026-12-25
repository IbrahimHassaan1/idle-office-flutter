import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/application/providers/boost_provider.dart';
import 'package:idle_office_tycoon/application/providers/engagement_provider.dart';
import 'package:idle_office_tycoon/application/providers/offline_provider.dart';
import 'package:idle_office_tycoon/application/providers/prestige_provider.dart';
import 'package:idle_office_tycoon/core/formatters/number_formatter.dart';
import 'package:idle_office_tycoon/core/theme/app_theme.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/boost_timer.dart';
import 'package:idle_office_tycoon/domain/models/game_state.dart';
import 'package:idle_office_tycoon/domain/models/office_event.dart';
import 'package:idle_office_tycoon/domain/models/offline_summary.dart';
import 'package:idle_office_tycoon/presentation/flame/office_game.dart';
import 'package:idle_office_tycoon/presentation/screens/achievements_screen.dart';
import 'package:idle_office_tycoon/presentation/screens/store_screen.dart';
import 'package:idle_office_tycoon/presentation/widgets/bulk_buy_toggle.dart';
import 'package:idle_office_tycoon/presentation/widgets/hud/top_currency_bar.dart';
import 'package:idle_office_tycoon/presentation/widgets/modals/daily_reward_modal.dart';
import 'package:idle_office_tycoon/presentation/widgets/modals/event_choice_dialog.dart';
import 'package:idle_office_tycoon/presentation/widgets/modals/ipo_confirm_modal.dart';
import 'package:idle_office_tycoon/presentation/widgets/modals/welcome_back_dialog.dart';
import 'package:idle_office_tycoon/presentation/widgets/tap_button.dart';
import 'package:idle_office_tycoon/presentation/widgets/upgrade_sheet/department_list_sheet.dart';
import 'package:idle_office_tycoon/presentation/widgets/upgrade_sheet/shareholder_tree_sheet.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  /// Persistent Flame game instance for the office diorama.
  final OfficeGame _officeGame = OfficeGame();

  String? _floatingTapText;
  Offset _floatingTapOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    // Surface the daily login reward shortly after the session starts (only
    // when a claim is actually due). Post-frame so providers are ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShowDailyReward();
    });
  }

  void _maybeShowDailyReward() {
    final controller = ref.read(engagementControllerProvider.notifier);
    final dayIndex = controller.claimableDayIndex;
    if (dayIndex == null) return;

    final completed = ref.read(gameStateProvider).currentStreakDays;
    DailyRewardModal.show(
      context,
      claimableDayIndex: dayIndex,
      completedStreak: completed,
      onClaim: () async {
        controller.claimDailyReward();
        if (mounted) Navigator.of(context).pop();
      },
    );
  }

  void _showEventDialog(OfficeEventConfig event) {
    final controller = ref.read(engagementControllerProvider.notifier);
    EventChoiceDialog.show(
      context,
      event: event,
      heldGems: ref.read(gameStateProvider).gems,
      canAfford: controller.canAfford,
      onChoose: (choice) {
        controller.chooseEventOption(choice);
        if (mounted) Navigator.of(context).pop();
      },
      onDismiss: () {
        controller.dismissEvent();
        if (mounted) Navigator.of(context).pop();
      },
    );
  }

  /// Presents the "Welcome Back" modal for [summary]. The optional rewarded-ad
  /// doubling closes the dialog and re-opens it with the doubled summary so the
  /// player sees the updated amount — the reward is 100% opt-in and the base
  /// earnings are already credited, so dismissing forfeits nothing.
  void _showWelcomeBack(OfflineEarningsSummary summary) {
    WelcomeBackDialog.show(
      context,
      summary,
      onCollect: () {
        ref.read(offlineControllerProvider.notifier).dismissWelcomeBack();
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
      onDoubleWithAd: () async {
        final earned = await ref
            .read(offlineControllerProvider.notifier)
            .doubleWithRewardedAd();
        if (!mounted) return;
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
        if (earned) {
          final doubled = ref.read(offlineControllerProvider);
          if (doubled != null) _showWelcomeBack(doubled);
        }
      },
    );
  }

  void _showAchievementBanner() {
    final controller = ref.read(engagementControllerProvider.notifier);
    final queue = ref.read(engagementControllerProvider).unlockQueue;
    if (queue.isEmpty) return;
    final achievement = queue.first;

    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Achievement unlocked: ${achievement.title}  '
                  '(+${achievement.gemReward} Gems)',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    controller.acknowledgeNextAchievement();
  }

  void _onWorkHardTap() {
    final notifier = ref.read(gameStateProvider.notifier);
    final awardedBonus = notifier.tapWorkHard();

    setState(() {
      _floatingTapText = '+${NumberFormatter.format(awardedBonus, prefix: '\$')}';
      _floatingTapOffset = const Offset(0, -30);
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          _floatingTapText = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameStateProvider);
    final configsAsync = ref.watch(departmentConfigsProvider);

    // Activate the offline lifecycle controller and surface the "Welcome Back"
    // modal whenever a fresh offline summary is staged on resume. We only react
    // to the null → summary transition so the rewarded-ad doubling (which
    // mutates the summary in place) doesn't stack a second dialog behind the
    // first; the doubling path re-shows the dialog explicitly instead.
    ref.listen<OfflineEarningsSummary?>(offlineControllerProvider,
        (previous, next) {
      if (next != null && previous == null) {
        _showWelcomeBack(next);
      }
    });

    // Reactive IPO opportunity (pending shares + multiplier) for the HUD badge.
    final ipoPreview = ref.watch(ipoPreviewProvider);

    // Engagement (User Story 5): drive event modals and achievement banners
    // imperatively so a rebuild never re-pops an already-shown dialog.
    ref.listen<EngagementState>(engagementControllerProvider,
        (previous, next) {
      if (next.pendingEvent != null && next.pendingEvent != previous?.pendingEvent) {
        _showEventDialog(next.pendingEvent!);
      }
      if (next.unlockQueue.length > (previous?.unlockQueue.length ?? 0)) {
        _showAchievementBanner();
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Slate 900
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        centerTitle: true,
        title: Text(
          'IDLE OFFICE',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
            color: Colors.white,
          ),
        ),
        actions: [
          // VIP Founder entitlement badge (User Story 6) — only shown once the
          // permanent ad-free + income bonus pack is owned.
          if (gameState.isVipPurchased)
            const IconButton(
              tooltip: 'VIP Founder — ad-free + 10% income',
              onPressed: null,
              icon: Icon(Icons.workspace_premium_rounded,
                  color: Color(0xFFF59E0B)),
            ),
          // Executive Store — optional, strictly opt-in monetization.
          IconButton(
            tooltip: 'Store',
            onPressed: () => StoreScreen.open(context),
            icon: const Icon(Icons.storefront_rounded,
                color: Color(0xFF10B981)),
          ),
          // Achievements showcase (User Story 5).
          IconButton(
            tooltip: 'Achievements',
            onPressed: () => AchievementsScreen.open(context),
            icon: const Icon(Icons.emoji_events_rounded,
                color: Color(0xFFF59E0B)),
          ),
          // Shareholder Boardroom perk tree
          IconButton(
            tooltip: 'Shareholder Boardroom',
            onPressed: () => ShareholderTreeSheet.show(context),
            icon: const Icon(Icons.account_balance_rounded,
                color: Color(0xFF94A3B8)),
          ),
          // IPO — surfaces a ready badge once at least one share is claimable.
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              tooltip: 'Execute IPO',
              onPressed: () => IpoConfirmModal.show(
                context,
                ipoPreview,
                onConfirm: () =>
                    ref.read(prestigeControllerProvider.notifier).confirmIpo(),
              ),
              icon: Badge(
                isLabelVisible: ipoPreview.canIpo,
                backgroundColor: const Color(0xFF10B981),
                label: Text('${ipoPreview.pendingShares}'),
                child: const Icon(Icons.trending_up_rounded,
                    color: Color(0xFFF59E0B)),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: configsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFF10B981)),
          ),
          error: (err, _) => Center(
            child: Text(
              'Error loading balance: $err',
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
          data: (configs) {
            final notifier = ref.read(gameStateProvider.notifier);
            final totalIncomeRate = notifier.totalIncomeRate();

            // Keep the diorama in sync with the number of unlocked departments.
            final unlockedCount = gameState.departments.values
                .where((d) => d.isUnlocked)
                .length;
            _officeGame.setActiveDepartments(unlockedCount);

            return Column(
              children: [
                // 1. Top HUD Currency & Gem Bar
                TopCurrencyBar(
                  cash: gameState.cash,
                  incomePerSecond: totalIncomeRate,
                  gems: gameState.gems,
                ),

                // 2. Interactive Office Diorama (Flame canvas + overlays)
                Expanded(
                  flex: 5,
                  child: _buildOffice(totalIncomeRate),
                ),

                // 3. Work Hard Active Tap Target
                TapButton(onTap: _onWorkHardTap),
                const SizedBox(height: 12),

                // 3b. Coffee Frenzy rewarded-ad booster (User Story 6).
                _buildBoostBar(gameState),

                // 4. Upgrade Section Header & Bulk Buy Switcher
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'DEPARTMENTS',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 1.0,
                        ),
                      ),
                      BulkBuyToggle(
                        currentMode: gameState.bulkBuyMode,
                        onModeChanged: (newMode) {
                          ref.read(gameStateProvider.notifier).setBulkBuyMode(newMode);
                        },
                      ),
                    ],
                  ),
                ),

                // 5. Multi-Department Upgrade Drawer
                const Expanded(
                  flex: 3,
                  child: DepartmentListSheet(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Rewarded-ad "Coffee Frenzy" booster bar (User Story 6, FR-050).
  ///
  /// 100% opt-in: tapping the button plays a rewarded video and, on completion,
  /// stacks a 20-minute 2x income window (capped at 2h). The remaining time is
  /// read live from [GameState.boostRemainingSeconds] which the tick loop
  /// drains, so the label stays in sync without a dedicated timer widget.
  Widget _buildBoostBar(GameState gameState) {
    final timer = BoostTimer(remainingSeconds: gameState.boostRemainingSeconds);
    final isAdShowing = ref.watch(boostControllerProvider).isAdShowing;
    final bool adReady = ref.read(adServiceProvider).isReady;
    final bool canWatch = !gameState.isVipPurchased && adReady && !isAdShowing;
    final double fill =
        (timer.remainingSeconds / BoostTimer.maxStackSeconds).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF17283B), Color(0xFF192B3E)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: timer.isActive
                ? AppColors.tint(AppColors.gold, 0.30)
                : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Coffee "C" chip
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF533B27),
                    borderRadius: BorderRadius.circular(9),
                    border:
                        Border.all(color: const Color(0xFF926633)),
                  ),
                  child: Text(
                    'C',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFFBBF24),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: 'COFFEE FRENZY ',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.text,
                          ),
                          children: const [
                            TextSpan(
                              text: '2×',
                              style: TextStyle(color: Color(0xFFFBBF24)),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 11,
                            color: timer.isActive
                                ? AppColors.textSecondary
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timer.isActive
                                ? '${timer.remainingLabel} remaining'
                                : 'No active boost',
                            style: GoogleFonts.outfit(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Right action: ad-free label (VIP) or gold watch-ad pill.
                if (gameState.isVipPurchased)
                  Text(
                    'Ad-free ✓',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  )
                else
                  GestureDetector(
                    onTap: canWatch
                        ? () => ref
                            .read(boostControllerProvider.notifier)
                            .activateViaAd()
                        : null,
                    child: Opacity(
                      opacity: canWatch ? 1 : 0.5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.tint(AppColors.gold, 0.07),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                              color: AppColors.tint(AppColors.gold, 0.33)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isAdShowing)
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFFFBBF24)),
                              )
                            else
                              const Icon(Icons.play_arrow_rounded,
                                  size: 15, color: Color(0xFFFBBF24)),
                            const SizedBox(width: 5),
                            Text(
                              isAdShowing ? 'Loading…' : '+20 MIN',
                              style: GoogleFonts.outfit(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFFBBF24),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (timer.isActive) ...[
              const SizedBox(height: 8),
              // 2px gold timer track draining as the boost expires.
              ClipRRect(
                borderRadius: BorderRadius.circular(1),
                child: Stack(
                  children: [
                    Container(height: 2, color: AppColors.border),
                    FractionallySizedBox(
                      widthFactor: fill,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          boxShadow: [AppGlow.glow(AppColors.gold, blur: 8)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOffice(BigNumber totalIncomeRate) {
    return Container(
      margin: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(color: const Color(0xFF334155), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Flame isometric office viewport
          Positioned.fill(
            child: GameWidget(game: _officeGame),
          ),

          // Headquarters floor badge
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
              ),
              child: Text(
                'HEADQUARTERS: LIVE OFFICE FLOOR',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF10B981),
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),

          // Aggregate income readout
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Earning ${NumberFormatter.format(totalIncomeRate, prefix: '\$')}/sec automatically',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // Floating Tap Prompt
          if (_floatingTapText != null)
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.center,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  transform: Matrix4.translationValues(
                    _floatingTapOffset.dx,
                    _floatingTapOffset.dy,
                    0,
                  ),
                  child: Text(
                    _floatingTapText!,
                    style: GoogleFonts.outfit(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFF59E0B), // Gold
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
