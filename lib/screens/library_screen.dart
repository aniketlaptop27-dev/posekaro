import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../models/pose.dart';
import '../services/pose_repository.dart';
import '../services/settings_service.dart';
import '../theme.dart';

/// Pose library. Pops with the chosen [PoseItem].
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0; // 0 = poses, 1 = my photos
  String _category = 'all';
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 90,
    );
    if (picked == null || !mounted) return;
    final dir = await getApplicationDocumentsDirectory();
    final dest = File('${dir.path}/custom_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(picked.path).copy(dest.path);
    if (!mounted) return;
    context.read<SettingsService>().addCustomPhoto(dest.path);
    Navigator.of(context).pop(PoseItem.custom(dest.path));
  }

  List<PoseItem> _filtered(List<PoseItem> all, SettingsService settings) {
    return all.where((p) {
      if (_category == 'saved') {
        if (!settings.isBookmarked(p.id)) return false;
      } else if (_category != 'all' && p.category != _category) {
        return false;
      }
      switch (settings.genderFilter) {
        case GenderFilter.female:
          if (p.gender == PoseGender.male) return false;
          break;
        case GenderFilter.male:
          if (p.gender == PoseGender.female) return false;
          break;
        case GenderFilter.all:
          break;
      }
      return p.matchesQuery(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<PoseRepository>();
    final settings = context.watch<SettingsService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Poses', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('${repo.poses.length} poses',
                  style: const TextStyle(color: Brand.textDim, fontSize: 13)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Brand.surface,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  _TabPill(label: 'Poses', selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
                  _TabPill(label: 'My photos', selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _tab == 0 ? _buildPoses(repo, settings) : _buildMyPhotos(settings),
          ),
        ],
      ),
    );
  }

  Widget _buildPoses(PoseRepository repo, SettingsService settings) {
    final poses = _filtered(repo.poses, settings);
    final cats = [
      const PoseCategory(id: 'all', name: 'All'),
      const PoseCategory(id: 'saved', name: 'Saved'),
      ...repo.categories,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search (e.g. "stairs", "saree", "flash")',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                    filled: true,
                    fillColor: Brand.surface,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<GenderFilter>(
                tooltip: 'Filter',
                initialValue: settings.genderFilter,
                onSelected: settings.setGender,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: GenderFilter.all, child: Text('All poses')),
                  PopupMenuItem(value: GenderFilter.female, child: Text('Women')),
                  PopupMenuItem(value: GenderFilter.male, child: Text('Men')),
                ],
                child: Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: settings.genderFilter == GenderFilter.all ? Brand.surface : Brand.coral,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.tune_rounded),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = cats[i];
              final sel = c.id == _category;
              return ChoiceChip(
                selected: sel,
                showCheckmark: false,
                avatar: c.id == 'all'
                    ? null
                    : Icon(c.icon, size: 16, color: sel ? Colors.white : Brand.textDim),
                label: Text(c.name),
                labelStyle: TextStyle(
                  color: sel ? Colors.white : Brand.text,
                  fontWeight: FontWeight.w600,
                ),
                selectedColor: Brand.coral,
                backgroundColor: Brand.surface,
                side: BorderSide.none,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                onSelected: (_) => setState(() => _category = c.id),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: poses.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      repo.poses.isEmpty
                          ? 'No pose images in this build yet. Add your Gemini images and rebuild (see README).'
                          : _category == 'saved'
                              ? 'Tap the bookmark on any pose to save it here.'
                              : 'No poses found.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Brand.textDim),
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 3 / 4,
                  ),
                  itemCount: poses.length,
                  itemBuilder: (_, i) {
                    final p = poses[i];
                    return PoseTile(
                      pose: p,
                      bookmarked: settings.isBookmarked(p.id),
                      onTap: () => Navigator.of(context).pop(p),
                      onBookmark: () => settings.toggleBookmark(p.id),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildMyPhotos(SettingsService settings) {
    final photos = settings.customPhotos.where((p) => File(p).existsSync()).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        GestureDetector(
          onTap: _pickFromGallery,
          child: Container(
            height: 110,
            decoration: BoxDecoration(
              color: Brand.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Brand.outline),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_photo_alternate_rounded, color: Brand.coral, size: 32),
                SizedBox(width: 12),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Copy a pose from your gallery',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text('Pinterest screenshots work great',
                        style: TextStyle(color: Brand.textDim)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (photos.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 3 / 4,
            ),
            itemCount: photos.length,
            itemBuilder: (_, i) {
              final path = photos[i];
              return GestureDetector(
                onTap: () => Navigator.of(context).pop(PoseItem.custom(path)),
                onLongPress: () => settings.removeCustomPhoto(path),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(File(path), fit: BoxFit.cover),
                ),
              );
            },
          ),
        if (photos.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Long-press a photo to remove it.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Brand.textDim, fontSize: 12)),
          ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          decoration: BoxDecoration(
            gradient: selected ? Brand.gradient : null,
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : Brand.textDim,
              )),
        ),
      ),
    );
  }
}

class PoseTile extends StatelessWidget {
  const PoseTile({
    super.key,
    required this.pose,
    required this.bookmarked,
    required this.onTap,
    required this.onBookmark,
  });

  final PoseItem pose;
  final bool bookmarked;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final provider = poseImageProvider(pose.thumb);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: Brand.surfaceHigh),
            if (provider != null)
              Image(
                image: provider,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(categoryIcon(pose.category), color: Brand.textDim),
              ),
            Positioned(
              top: 2,
              right: 2,
              child: IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                onPressed: onBookmark,
                icon: Icon(
                  bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: bookmarked ? Brand.coral : Colors.white,
                  shadows: const [Shadow(blurRadius: 6, color: Colors.black54)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
