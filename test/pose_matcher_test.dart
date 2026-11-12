import 'package:flutter_test/flutter_test.dart';
import 'package:posekaro/services/pose_matcher.dart';

void main() {
  const ref = PoseAngles({
    'leftElbow': 170,
    'rightElbow': 90,
    'leftShoulder': 20,
    'rightShoulder': 150,
    'leftKnee': 175,
    'rightKnee': 175,
  });

  test('identical pose scores 100%', () {
    final r = PoseMatcher.compare(ref, ref)!;
    expect(r.score, closeTo(1.0, 0.001));
    expect(r.hint, isNull);
  });

  test('mirrored copy also matches', () {
    final r = PoseMatcher.compare(ref.mirrored(), ref)!;
    expect(r.score, closeTo(1.0, 0.001));
  });

  test('a wrong arm gives a lower score and a tip', () {
    final live = PoseAngles({...ref.values, 'rightShoulder': 30.0});
    final r = PoseMatcher.compare(live, ref)!;
    expect(r.score, lessThan(0.9));
    expect(r.hint, isNotNull);
  });

  test('too few joints returns null', () {
    const live = PoseAngles({'leftElbow': 100});
    expect(PoseMatcher.compare(live, ref), isNull);
  });
}
