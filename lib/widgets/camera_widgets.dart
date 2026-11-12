import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../models/pose.dart';
import '../services/pose_repository.dart';
import '../theme.dart';

/// The see-through reference photo. Drag to move, pinch to resize.
class PoseOverlay extends StatefulWidget {
  const PoseOverlay({
    super.key,
    required this.pose,
    required this.opacity,
    required this.flipped,
    required this.onClose,
  });

  final PoseItem pose;
  final double opacity;
  final bool flipped;
  final VoidCallback onClose;

  @override
  State<PoseOverlay> createState() => _PoseOverlayState();
}

class _PoseOverlayState extends State<PoseOverlay> {
  Offset? _pos; // top-left
  double _width = 0;
  double _startWidth = 0;
  Offset _startFocal = Offset.zero;
  Offset _startPos = Offset.zero;

  @override
  void didUpdateWidget(covariant PoseOverlay old) {
    super.didUpdateWidget(old);
    if (old.pose.id != widget.pose.id) _pos = null; // re-center new poses
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (_pos == null) {
        _width = c.maxWidth * 0.72;
        final h = _width * 4 / 3;
        _pos = Offset((c.maxWidth - _width) / 2, (c.maxHeight - h) / 2);
      }
      final height = _width * 4 / 3;
      final provider = poseImageProvider(widget.pose.image);
      return Stack(
        children: [
          Positioned(
            left: _pos!.dx,
            top: _pos!.dy,
            width: _width,
            height: height,
            child: GestureDetector(
              onScaleStart: (d) {
                _startWidth = _width;
                _startFocal = d.focalPoint;
                _startPos = _pos!;
              },
              onScaleUpdate: (d) {
                setState(() {
                  final newW = (_startWidth * d.scale)
                      .clamp(c.maxWidth * 0.3, c.maxWidth * 1.6)
                      .toDouble();
                  // keep the overlay centred on the fingers while scaling
                  final dw = newW - _startWidth;
                  _width = newW;
                  _pos = _startPos +
                      (d.focalPoint - _startFocal) -
                      Offset(dw / 2, dw * 4 / 3 / 2);
                });
              },
              child: Opacity(
                opacity: widget.opacity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.diagonal3Values(widget.flipped ? -1 : 1, 1, 1),
                    child: provider == null
                        ? _MissingImage(pose: widget.pose)
                        : Image(
                            image: provider,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            errorBuilder: (_, __, ___) => _MissingImage(pose: widget.pose),
                          ),
                  ),
                ),
              ),
            ),
          ),
          // close button
          Positioned(
            left: _pos!.dx + _width - 16,
            top: _pos!.dy - 12,
            child: GestureDetector(
              onTap: widget.onClose,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Brand.coral,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(blurRadius: 6, color: Colors.black45)],
                ),
                child: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage({required this.pose});
  final PoseItem pose;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Brand.surfaceHigh,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(categoryIcon(pose.category), color: Brand.textDim, size: 36),
          const SizedBox(height: 8),
          Text(pose.title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.textDim, fontSize: 12)),
        ],
      ),
    );
  }
}

/// Vertical opacity slider with a contrast icon on top and % label below.
class OpacitySlider extends StatelessWidget {
  const OpacitySlider({super.key, required this.value, required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.contrast_rounded, color: Colors.white, size: 20),
          SizedBox(
            height: 160,
            child: RotatedBox(
              quarterTurns: 3,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: Colors.white,
                  inactiveTrackColor: Colors.white24,
                  thumbColor: Colors.white,
                  overlayShape: SliderComponentShape.noOverlay,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                ),
                child: Slider(value: value, min: 0.1, max: 0.9, onChanged: onChanged),
              ),
            ),
          ),
          Text('${(value * 100).round()}%',
              style: const TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Small round translucent icon button used on the camera screen.
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.active = false,
    this.label,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final bool active;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: active ? Brand.coral : Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: label != null
            ? Text(label!,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))
            : Icon(icon, color: Colors.white, size: size * 0.5),
      ),
    );
  }
}

/// Rule-of-thirds grid.
class GridOverlay extends StatelessWidget {
  const GridOverlay({super.key});

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _GridPainter()));
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final x = size.width * i / 3;
      final y = size.height * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Horizon level using the accelerometer. Turns green when the phone is level.
class LevelIndicator extends StatefulWidget {
  const LevelIndicator({super.key});

  @override
  State<LevelIndicator> createState() => _LevelIndicatorState();
}

class _LevelIndicatorState extends State<LevelIndicator> {
  StreamSubscription<AccelerometerEvent>? _sub;
  double _roll = 0; // degrees

  @override
  void initState() {
    super.initState();
    _sub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen((e) {
      final roll = math.atan2(e.x, e.y) * 180 / math.pi;
      // light smoothing
      setState(() => _roll = _roll * 0.8 + roll * 0.2);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = _roll.abs() < 1.5;
    final color = level ? Brand.success : Colors.white;
    return IgnorePointer(
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 30, height: 2, color: color.withValues(alpha: 0.7)),
            const SizedBox(width: 8),
            Transform.rotate(
              angle: _roll * math.pi / 180,
              child: Container(width: 110, height: 2, color: color),
            ),
            const SizedBox(width: 8),
            Container(width: 30, height: 2, color: color.withValues(alpha: 0.7)),
          ],
        ),
      ),
    );
  }
}

/// Live match score pill with a coaching tip.
class MatchBadge extends StatelessWidget {
  const MatchBadge({
    super.key,
    required this.score,
    required this.hint,
    required this.locked,
    required this.analyzing,
  });

  final double? score;
  final String? hint;
  final bool locked;
  final bool analyzing;

  @override
  Widget build(BuildContext context) {
    String text;
    Color color = Colors.white;
    if (analyzing) {
      text = 'Reading pose…';
    } else if (score == null) {
      text = 'Step into frame';
    } else {
      final pct = (score! * 100).round();
      text = '$pct% match';
      color = score! >= 0.85
          ? Brand.success
          : score! >= 0.65
              ? Brand.gold
              : Colors.white;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: color),
              const SizedBox(width: 6),
              Text(text,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w700, fontSize: 14)),
            ],
          ),
        ),
        if (score != null && (hint != null || locked)) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (locked) ...[
                  const Icon(Icons.lock_rounded, size: 13, color: Brand.gold),
                  const SizedBox(width: 4),
                ],
                Text(
                  locked ? 'Pro: live tips + auto-capture' : hint!,
                  style: TextStyle(
                      color: locked ? Brand.gold : Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Horizontal zoom control: "1.0×" chip + slider.
class ZoomBar extends StatelessWidget {
  const ZoomBar({
    super.key,
    required this.zoom,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final double zoom, min, max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    if (max <= min) return const SizedBox.shrink();
    return Container(
      height: 34,
      width: 220,
      padding: const EdgeInsets.only(left: 6, right: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                activeTrackColor: Colors.white,
                inactiveTrackColor: Colors.white24,
                thumbColor: Colors.white,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: zoom.clamp(min, max).toDouble(),
                min: min,
                max: max,
                onChanged: onChanged,
              ),
            ),
          ),
          Text('${zoom.toStringAsFixed(1)}×',
              style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}
