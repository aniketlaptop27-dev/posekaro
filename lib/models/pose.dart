import 'package:flutter/material.dart';

enum PoseGender { female, male, any }

PoseGender _parseGender(String? v) {
  switch (v) {
    case 'female':
      return PoseGender.female;
    case 'male':
      return PoseGender.male;
    default:
      return PoseGender.any;
  }
}

class PoseCategory {
  const PoseCategory({required this.id, required this.name});
  final String id;
  final String name;

  IconData get icon => categoryIcon(id);

  factory PoseCategory.fromJson(Map<String, dynamic> j) =>
      PoseCategory(id: j['id'] as String, name: j['name'] as String);
}

IconData categoryIcon(String id) {
  switch (id) {
    case 'old_money':
      return Icons.diamond_outlined;
    case 'street':
      return Icons.location_city_rounded;
    case 'candid':
      return Icons.directions_walk_rounded;
    case 'mirror':
      return Icons.crop_portrait_rounded;
    case 'sitting':
      return Icons.chair_alt_rounded;
    case 'cafe':
      return Icons.local_cafe_rounded;
    case 'travel':
      return Icons.landscape_rounded;
    case 'desi':
      return Icons.celebration_rounded;
    case 'night':
      return Icons.flash_on_rounded;
    case 'moody':
      return Icons.filter_drama_rounded;
    case 'saved':
      return Icons.bookmark_rounded;
    default:
      return Icons.photo_camera_rounded;
  }
}

class PoseItem {
  const PoseItem({
    required this.id,
    required this.title,
    required this.category,
    required this.gender,
    required this.tags,
    required this.image,
    required this.thumb,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String category;
  final PoseGender gender;
  final List<String> tags;

  /// Image location: asset:... or file:...
  final String image;
  final String thumb;

  /// True for photos picked from your own gallery.
  final bool isCustom;

  factory PoseItem.fromJson(Map<String, dynamic> j, String Function(String) resolve) {
    final image = resolve(j['image'] as String);
    return PoseItem(
      id: j['id'] as String,
      title: j['title'] as String? ?? '',
      category: j['category'] as String? ?? 'street',
      gender: _parseGender(j['gender'] as String?),
      tags: (j['tags'] as List?)?.cast<String>() ?? const [],
      image: image,
      thumb: j['thumb'] == null ? image : resolve(j['thumb'] as String),
    );
  }

  factory PoseItem.custom(String filePath) => PoseItem(
        id: 'custom:$filePath',
        title: 'My photo',
        category: 'custom',
        gender: PoseGender.any,
        tags: const [],
        image: 'file:$filePath',
        thumb: 'file:$filePath',
        isCustom: true,
      );

  bool matchesQuery(String q) {
    if (q.isEmpty) return true;
    final needle = q.toLowerCase();
    return title.toLowerCase().contains(needle) ||
        category.toLowerCase().contains(needle) ||
        tags.any((t) => t.toLowerCase().contains(needle));
  }
}
