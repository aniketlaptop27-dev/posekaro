import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/settings_service.dart';
import '../theme.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => _SettingsBody(scroll: scroll),
    ),
  );
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody({required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();

    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Brand.outline, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Text('Settings', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const Spacer(),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
          ],
        ),
        const _Header('Composition'),
        _Group(children: [
          SwitchListTile(title: const Text('Grid'), value: s.showGrid, onChanged: s.setGrid),
          SwitchListTile(title: const Text('Level'), value: s.showLevel, onChanged: s.setLevel),
        ]),
        const _Note('Guides show on the camera only. They are not saved in your photo.'),
        const _Header('Smart match'),
        _Group(children: [
          SwitchListTile(
            title: const Text('Live match score + tips'),
            subtitle: const Text('Compares your body to the reference pose'),
            value: s.smartMatch,
            onChanged: s.setSmartMatch,
          ),
          SwitchListTile(
            title: const Text('Auto-capture'),
            subtitle: const Text('Takes the photo when you match'),
            value: s.autoCapture,
            onChanged: s.setAutoCapture,
          ),
          if (s.autoCapture)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  const Text('Strictness', style: TextStyle(color: Brand.textDim)),
                  Expanded(
                    child: Slider(
                      value: s.matchThreshold,
                      min: 0.7,
                      max: 0.95,
                      divisions: 5,
                      label: '${(s.matchThreshold * 100).round()}%',
                      onChanged: s.setMatchThreshold,
                    ),
                  ),
                  Text('${(s.matchThreshold * 100).round()}%'),
                ],
              ),
            ),
        ]),
        const _Header('Pose library'),
        SegmentedButton<GenderFilter>(
          segments: const [
            ButtonSegment(value: GenderFilter.all, label: Text('All')),
            ButtonSegment(value: GenderFilter.female, label: Text('Women')),
            ButtonSegment(value: GenderFilter.male, label: Text('Men')),
          ],
          selected: {s.genderFilter},
          onSelectionChanged: (v) => s.setGender(v.first),
        ),
        const _Header('About'),
        _Group(children: [
          const ListTile(
            title: Text(AppConfig.appName),
            subtitle: Text('Personal build · all features unlocked'),
            trailing: Text(AppConfig.appVersion, style: TextStyle(color: Brand.textDim)),
          ),
        ]),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
        child: Text(text.toUpperCase(),
            style: const TextStyle(
                color: Brand.textDim, fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
      );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
        child: Text(text, style: const TextStyle(color: Brand.textDim, fontSize: 12)),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Brand.surfaceHigh, borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
}
