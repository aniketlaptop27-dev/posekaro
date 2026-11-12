import 'dart:async';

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

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Show any Flutter error on screen instead of a blank or closed app.
    ErrorWidget.builder = (details) => _ErrorView(message: details.exceptionAsString());

    try {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

      final prefs = await SharedPreferences.getInstance();
      final repo = PoseRepository();
      try {
        await repo.load();
      } catch (e) {
        debugPrint('Pose library failed to load: $e'); // app still opens, library empty
      }

      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: repo),
            ChangeNotifierProvider(create: (_) => SettingsService(prefs)),
          ],
          child: const PoseKaroApp(),
        ),
      );
    } catch (e, st) {
      runApp(MaterialApp(home: _ErrorView(message: '$e\n\n$st')));
    }
  }, (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
  });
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

/// Readable error screen (screenshot it and send it to get a fix).
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0E0B10),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(
            'PoseKaro hit an error. Screenshot this:\n\n$message',
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ),
    );
  }
}
