import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../models/pose.dart';
import 'pose_repository.dart';

/// Joint angles that describe a body pose. Interior angles are used because
/// they don't change with distance, position in frame, or camera rotation.
class PoseAngles {
  const PoseAngles(this.values);
  final Map<String, double> values; // joint name -> degrees (0..180)

  bool get isUsable => values.length >= 4;

  static const _defs = <String, List<PoseLandmarkType>>{
    'leftElbow': [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    'rightElbow': [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    'leftShoulder': [PoseLandmarkType.leftHip, PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    'rightShoulder': [PoseLandmarkType.rightHip, PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    'leftHip': [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    'rightHip': [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    'leftKnee': [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    'rightKnee': [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  };

  factory PoseAngles.fromPose(Pose pose, {double minLikelihood = 0.5}) {
    final out = <String, double>{};
    _defs.forEach((name, t) {
      final a = pose.landmarks[t[0]];
      final b = pose.landmarks[t[1]];
      final c = pose.landmarks[t[2]];
      if (a == null || b == null || c == null) return;
      if (a.likelihood < minLikelihood ||
          b.likelihood < minLikelihood ||
          c.likelihood < minLikelihood) {
        return;
      }
      out[name] = _angle(a.x, a.y, b.x, b.y, c.x, c.y);
    });
    return PoseAngles(out);
  }

  static double _angle(double ax, double ay, double bx, double by, double cx, double cy) {
    final v1x = ax - bx, v1y = ay - by, v2x = cx - bx, v2y = cy - by;
    final dot = v1x * v2x + v1y * v2y;
    final m = math.sqrt(v1x * v1x + v1y * v1y) * math.sqrt(v2x * v2x + v2y * v2y);
    if (m == 0) return 180;
    final cos = (dot / m).clamp(-1.0, 1.0).toDouble();
    return math.acos(cos) * 180 / math.pi;
  }

  /// Same pose with left/right swapped (for mirrored copies).
  PoseAngles mirrored() {
    final out = <String, double>{};
    values.forEach((k, v) {
      final swapped = k.startsWith('left')
          ? 'right${k.substring(4)}'
          : 'left${k.substring(5)}';
      out[swapped] = v;
    });
    return PoseAngles(out);
  }

  Map<String, dynamic> toJson() => values;
  factory PoseAngles.fromJson(Map<String, dynamic> j) =>
      PoseAngles(j.map((k, v) => MapEntry(k, (v as num).toDouble())));
}

class MatchResult {
  const MatchResult({required this.score, this.hint});
  final double score; // 0..1
  final String? hint;
}

class PoseMatcher {
  /// Degrees of difference at which a joint scores zero.
  static const _tolerance = 70.0;

  /// Compares the live body to the reference. Tries both the direct and the
  /// mirrored mapping and keeps the better one, so users can copy the pose
  /// either way round.
  static MatchResult? compare(PoseAngles live, PoseAngles ref) {
    final a = _score(live, ref);
    final b = _score(live, ref.mirrored());
    final best = (a == null)
        ? b
        : (b == null)
            ? a
            : (a.score >= b.score ? a : b);
    return best;
  }

  static MatchResult? _score(PoseAngles live, PoseAngles ref) {
    var total = 0.0;
    var n = 0;
    String? worstJoint;
    var worstDiff = 0.0;
    var worstSigned = 0.0;
    ref.values.forEach((joint, refAngle) {
      final liveAngle = live.values[joint];
      if (liveAngle == null) return;
      final diff = (liveAngle - refAngle).abs();
      total += math.max(0.0, 1 - diff / _tolerance);
      n++;
      if (diff > worstDiff) {
        worstDiff = diff;
        worstJoint = joint;
        worstSigned = liveAngle - refAngle;
      }
    });
    if (n < 4) return null;
    final score = total / n;
    final hint = (worstJoint != null && worstDiff > 18)
        ? _hintFor(worstJoint!, worstSigned)
        : null;
    return MatchResult(score: score, hint: hint);
  }

  static String _hintFor(String joint, double signedDiff) {
    final side = joint.startsWith('left') ? 'left' : 'right';
    final part = joint.substring(side.length).toLowerCase();
    final tooOpen = signedDiff > 0; // live angle bigger than reference
    switch (part) {
      case 'elbow':
        return tooOpen ? 'Bend your $side arm more' : 'Straighten your $side arm';
      case 'shoulder':
        return tooOpen ? 'Lower your $side arm' : 'Raise your $side arm';
      case 'hip':
        return tooOpen ? 'Bend more at the hips' : 'Open up your hips / sit taller';
      case 'knee':
        return tooOpen ? 'Bend your $side knee more' : 'Straighten your $side leg';
    }
    return 'Almost there';
  }
}

/// Extracts and caches the joint angles of reference photos.
class ReferencePoseCache {
  final Map<String, PoseAngles?> _cache = {};
  PoseDetector? _detector;

  Future<PoseAngles?> anglesFor(PoseItem pose) async {
    if (_cache.containsKey(pose.id)) return _cache[pose.id];
    final file = await poseImageFile(pose.image);
    if (file == null) return null;
    final angles = await _analyze(file);
    _cache[pose.id] = angles;
    return angles;
  }

  Future<PoseAngles?> _analyze(File file) async {
    _detector ??= PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.single,
        model: PoseDetectionModel.accurate,
      ),
    );
    try {
      final poses = await _detector!.processImage(InputImage.fromFilePath(file.path));
      if (poses.isEmpty) return null;
      final angles = PoseAngles.fromPose(poses.first, minLikelihood: 0.3);
      return angles.isUsable ? angles : null;
    } catch (e) {
      debugPrint('Reference pose analysis failed: $e');
      return null;
    }
  }

  void dispose() => _detector?.close();
}
