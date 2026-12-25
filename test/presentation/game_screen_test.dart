import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/game_state.dart';
import 'package:idle_office_tycoon/domain/services/daily_reward_service.dart';
import 'package:idle_office_tycoon/presentation/screens/game_screen.dart';
import 'package:idle_office_tycoon/presentation/widgets/hud/top_currency_bar.dart';
import 'package:idle_office_tycoon/presentation/widgets/tap_button.dart';

void main() {
  testWidgets('GameScreen renders HUD, Work Hard button and Reception card', (tester) async {
    final mockConfigs = [
      DepartmentConfig(
        id: 'reception',
        displayName: 'Reception Desk',
        baseCost: BigNumber.fromDouble(10.0),
        costGrowthRate: 1.07,
        baseIncomePerSecond: BigNumber.fromDouble(1.0),
        managerHireCost: BigNumber.fromDouble(100.0),
        managerName: 'Pam',
        milestones: const [
          MilestoneConfig(level: 10, multiplier: 2.0),
        ],
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          departmentConfigsProvider.overrideWith((ref) => Future.value(mockConfigs)),
          // Seed the daily streak as already claimed today so the engagement
          // layer does not auto-pop the Daily Reward modal over the tap target;
          // this test focuses on the HUD + active-tap loop.
          gameStateProvider.overrideWith(
            (ref) => GameStateNotifier(
              departmentConfigs: mockConfigs,
              initialState: GameState.initial().copyWith(
                lastClaimedDayUtc: DailyRewardService.dayKey(DateTime.now().toUtc()),
                currentStreakDays: 1,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: GameScreen(),
        ),
      ),
    );

    // The Flame GameWidget runs a continuous vsync ticker, so pumpAndSettle
    // would never settle. Advance a few explicit frames to let the
    // departmentConfigs FutureProvider resolve and the data UI build.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    // Verify presence of TopCurrencyBar and TapButton
    expect(find.byType(TopCurrencyBar), findsOneWidget);
    expect(find.byType(TapButton), findsOneWidget);
    expect(find.text('Reception Desk'), findsOneWidget);
    expect(find.text('WORK HARD'), findsOneWidget);

    // Tap "Work Hard" button
    await tester.tap(find.byType(TapButton));
    await tester.pump();

    // Verify state updated and floating text triggered
    expect(find.textContaining('+\$'), findsWidgets);

    // Pump past the 600ms floating text timer
    await tester.pump(const Duration(milliseconds: 700));
  });
}
