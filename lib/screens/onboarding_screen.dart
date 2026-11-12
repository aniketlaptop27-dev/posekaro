import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/settings_service.dart';
import '../theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _pages = [
    (Icons.collections_rounded, 'Pick a pose',
        'Pinterest-style poses for men and women: street, old money, desi, mirror, night and more.'),
    (Icons.layers_rounded, 'See it on your camera',
        'The pose floats over the camera like a ghost. Line up with it and shoot.'),
    (Icons.auto_awesome_rounded, 'Get it perfect',
        'Smart match scores your pose live, coaches you, and takes the shot when you nail it.'),
  ];

  void _next() {
    if (_index < _pages.length - 1) {
      _page.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      return;
    }
    context.read<SettingsService>().setOnboarded();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            ShaderMask(
              shaderCallback: (r) => Brand.gradient.createShader(r),
              child: const Text(
                AppConfig.appName,
                style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            color: Brand.surface,
                            borderRadius: BorderRadius.circular(48),
                            border: Border.all(color: Brand.outline),
                          ),
                          child: ShaderMask(
                            shaderCallback: (r) => Brand.gradient.createShader(r),
                            child: Icon(p.$1, size: 84, color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 36),
                        Text(p.$2,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 26, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Text(p.$3,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Brand.textDim, fontSize: 16, height: 1.4)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _index ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _index ? Brand.coral : Brand.outline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: GradientButton(
                label: _index == _pages.length - 1 ? 'Get started' : 'Next',
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
