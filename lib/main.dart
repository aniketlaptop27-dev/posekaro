import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'screens/camera_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/pose_repository.dart';
import 'services/settings_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

  final prefs = await SharedPreferences.getInstance();
  final repo = PoseRepository();
  await repo.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: repo),
        ChangeNotifierProvider(create: (_) => SettingsService(prefs)),
      ],
      child: const PoseKaroApp(),
    ),
  );
}

class PoseKaroApp extends StatelessWidget {
  const PoseKaroApp({super.key});

  @override
  Widget build(BuildContext context) {
    final onboarded = context.select<SettingsService, bool>((s) => s.onboarded);
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: onboarded ? const CameraScreen() : const OnboardingScreen(),
    );
  }
}
