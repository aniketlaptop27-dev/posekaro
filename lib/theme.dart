import 'package:flutter/material.dart';

/// Strike A Pose brand: near-black with a hot coral -> magenta accent.
class Brand {
  Brand._();
  static const bg = Color(0xFF0E0B10);
  static const surface = Color(0xFF1A1620);
  static const surfaceHigh = Color(0xFF241F2C);
  static const outline = Color(0xFF342E3D);
  static const coral = Color(0xFFFF5A5F);
  static const magenta = Color(0xFFE6347A);
  static const gold = Color(0xFFFFC857);
  static const text = Color(0xFFF6F2F8);
  static const textDim = Color(0xFFA79FB2);
  static const success = Color(0xFF3DDC97);

  static const gradient = LinearGradient(
    colors: [coral, magenta],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Brand.coral,
      brightness: Brightness.dark,
      primary: Brand.coral,
      secondary: Brand.magenta,
      surface: Brand.surface,
    ),
    scaffoldBackgroundColor: Brand.bg,
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: Brand.bg,
      elevation: 0,
      centerTitle: false,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Brand.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.surfaceHigh,
      contentTextStyle: TextStyle(color: Brand.text),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : Brand.textDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Brand.coral : Brand.outline,
      ),
    ),
  );
}

/// Pill-shaped gradient button used for primary CTAs.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            gradient: Brand.gradient,
            borderRadius: BorderRadius.circular(height / 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(height / 2),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
