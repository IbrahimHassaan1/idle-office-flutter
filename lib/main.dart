import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:idle_office_tycoon/core/theme/app_theme.dart';
import 'package:idle_office_tycoon/presentation/screens/game_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enforce strict portrait mode per FR-061
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    const ProviderScope(
      child: IdleOfficeApp(),
    ),
  );
}

class IdleOfficeApp extends StatelessWidget {
  const IdleOfficeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Idle Office Tycoon',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.data(),
      home: const GameScreen(),
    );
  }
}
