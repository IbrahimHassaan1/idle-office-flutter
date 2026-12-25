import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/offline_summary.dart';
import 'package:idle_office_tycoon/presentation/widgets/modals/welcome_back_dialog.dart';

/// User Story 3 widget tests for the "Welcome Back" modal and its
/// rewarded-ad doubling presentation.
void main() {
  OfflineEarningsSummary summary10min({double multiplier = 1.0}) {
    const cap = Duration(minutes: 10);
    final base = BigNumber.fromDouble(36000.0); // 60/s * 600s
    return OfflineEarningsSummary(
      elapsedDuration: cap,
      cappedDuration: cap,
      baseEarnedCash: base,
      multiplier: multiplier,
      finalEarnedCash: base.multiplyByDouble(multiplier),
      isDoubledByRewardedAd: multiplier > 1.0,
    );
  }

  Future<void> pumpDialog(
    WidgetTester tester,
    OfflineEarningsSummary summary, {
    VoidCallback? onCollect,
    VoidCallback? onDoubleWithAd,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: WelcomeBackDialog(
              summary: summary,
              onCollect: onCollect ?? () {},
              onDoubleWithAd: onDoubleWithAd,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('displays away duration and offline cash earned', (tester) async {
    await pumpDialog(tester, summary10min());

    expect(find.text('WELCOME BACK!'), findsOneWidget);
    expect(find.textContaining('10m 0s'), findsOneWidget);
    // $36.00K formatted earnings
    expect(find.textContaining('36.00K'), findsOneWidget);
    expect(find.text('Cash earned offline'), findsOneWidget);
  });

  testWidgets('tapping the optional ad button requests doubling', (tester) async {
    bool doubled = false;
    await pumpDialog(
      tester,
      summary10min(),
      onDoubleWithAd: () => doubled = true,
    );

    await tester.tap(find.text('DOUBLE WITH AD'));
    await tester.pump();

    expect(doubled, isTrue);
  });

  testWidgets('Collect button dismisses via callback', (tester) async {
    bool collected = false;
    await pumpDialog(tester, summary10min(), onCollect: () => collected = true);

    await tester.tap(find.text('COLLECT'));
    await tester.pump();

    expect(collected, isTrue);
  });

  testWidgets('a doubled summary shows 2x earnings and disables the ad button',
      (tester) async {
    await pumpDialog(tester, summary10min(multiplier: 2.0));

    // 36,000 * 2 = 72,000 -> $72.00K
    expect(find.textContaining('72.00K'), findsOneWidget);
    expect(find.text('Doubled with Ad'), findsOneWidget);
    expect(find.text('DOUBLED'), findsOneWidget);
    expect(find.text('DOUBLE WITH AD'), findsNothing);

    // The disabled TextButton must not fire its callback.
    final button = tester.widget<TextButton>(find.byType(TextButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('notes the 8h cap when the raw duration exceeded it',
      (tester) async {
    final capped = OfflineEarningsSummary(
      elapsedDuration: const Duration(hours: 24),
      cappedDuration: const Duration(hours: 8),
      baseEarnedCash: BigNumber.fromDouble(1728000.0),
      multiplier: 1.0,
      finalEarnedCash: BigNumber.fromDouble(1728000.0),
    );
    await pumpDialog(tester, capped);

    expect(find.textContaining('capped at 8h'), findsOneWidget);
  });
}
