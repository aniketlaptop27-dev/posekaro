/// App-wide settings for the personal PoseKaro build.
class AppConfig {
  AppConfig._();

  static const appName = 'PoseKaro';
  static const tagline = 'Copy any pose in seconds';
  static const appVersion = '1.0.0';

  /// Default score (0-1) you must hold for auto-capture.
  static const defaultMatchThreshold = 0.85;

  /// How long the match must be held before auto-capture fires.
  static const autoCaptureHold = Duration(milliseconds: 700);
}
