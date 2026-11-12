import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../models/pose.dart';

/// Loads the pose library bundled inside the app (works fully offline).
class PoseRepository extends ChangeNotifier {
  static const _manifest = 'assets/pose_library/manifest.json';

  List<PoseCategory> categories = const [];
  List<PoseItem> poses = const [];

  Future<void> load() async {
    final json = jsonDecode(await rootBundle.loadString(_manifest)) as Map<String, dynamic>;
    String resolve(String p) {
      final path = p.startsWith('asset:') ? p.substring(6) : 'assets/pose_library/$p';
      return path.startsWith('assets/pose_library/') && !path.contains('..')
          ? 'asset:$path'
          : 'missing:';
    }

    categories = (json['categories'] as List)
        .map((c) => PoseCategory.fromJson(c as Map<String, dynamic>))
        .toList();
    poses = (json['poses'] as List)
        .map((p) => PoseItem.fromJson(p as Map<String, dynamic>, resolve))
        .where((p) => !p.image.startsWith('missing:'))
        .toList();
    notifyListeners();
  }

  PoseItem? byId(String id) {
    for (final p in poses) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// ImageProvider for a pose location (asset: / file:).
ImageProvider? poseImageProvider(String loc) {
  if (loc.startsWith('asset:')) return AssetImage(loc.substring(6));
  if (loc.startsWith('file:')) return FileImage(File(loc.substring(5)));
  return null;
}

/// Returns a local file for a pose image (ML Kit needs a file path).
Future<File?> poseImageFile(String loc) async {
  try {
    if (loc.startsWith('file:')) return File(loc.substring(5));
    if (loc.startsWith('asset:')) {
      final data = await rootBundle.load(loc.substring(6));
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/${loc.substring(6).replaceAll('/', '_')}');
      if (!await f.exists()) {
        await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
      }
      return f;
    }
  } catch (e) {
    debugPrint('poseImageFile failed for $loc: $e');
  }
  return null;
}
