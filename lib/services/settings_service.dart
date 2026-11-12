import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

enum GenderFilter { all, female, male }

/// User preferences + bookmarks + custom gallery photos.
class SettingsService extends ChangeNotifier {
  SettingsService(this._prefs) {
    showGrid = _prefs.getBool('grid') ?? false;
    showLevel = _prefs.getBool('level') ?? false;
    autoCapture = _prefs.getBool('autoCapture') ?? true;
    smartMatch = _prefs.getBool('smartMatch') ?? true;
    matchThreshold =
        _prefs.getDouble('matchThreshold') ?? AppConfig.defaultMatchThreshold;
    genderFilter = GenderFilter.values[_prefs.getInt('gender') ?? 0];
    bookmarks = (_prefs.getStringList('bookmarks') ?? const []).toSet();
    customPhotos = _prefs.getStringList('customPhotos') ?? <String>[];
    lastPoseId = _prefs.getString('lastPoseId');
    onboarded = _prefs.getBool('onboarded') ?? false;
  }

  final SharedPreferences _prefs;

  late bool showGrid;
  late bool showLevel;
  late bool autoCapture;
  late bool smartMatch;
  late double matchThreshold;
  late GenderFilter genderFilter;
  late Set<String> bookmarks;
  late List<String> customPhotos;
  String? lastPoseId;
  late bool onboarded;

  void setGrid(bool v) {
    showGrid = v;
    _prefs.setBool('grid', v);
    notifyListeners();
  }

  void setLevel(bool v) {
    showLevel = v;
    _prefs.setBool('level', v);
    notifyListeners();
  }

  void setAutoCapture(bool v) {
    autoCapture = v;
    _prefs.setBool('autoCapture', v);
    notifyListeners();
  }

  void setSmartMatch(bool v) {
    smartMatch = v;
    _prefs.setBool('smartMatch', v);
    notifyListeners();
  }

  void setMatchThreshold(double v) {
    matchThreshold = v;
    _prefs.setDouble('matchThreshold', v);
    notifyListeners();
  }

  void setGender(GenderFilter g) {
    genderFilter = g;
    _prefs.setInt('gender', g.index);
    notifyListeners();
  }

  bool isBookmarked(String id) => bookmarks.contains(id);

  void toggleBookmark(String id) {
    if (!bookmarks.remove(id)) bookmarks.add(id);
    _prefs.setStringList('bookmarks', bookmarks.toList());
    notifyListeners();
  }

  void addCustomPhoto(String path) {
    customPhotos.remove(path);
    customPhotos.insert(0, path);
    if (customPhotos.length > 30) customPhotos = customPhotos.sublist(0, 30);
    _prefs.setStringList('customPhotos', customPhotos);
    notifyListeners();
  }

  void removeCustomPhoto(String path) {
    customPhotos.remove(path);
    _prefs.setStringList('customPhotos', customPhotos);
    notifyListeners();
  }

  void setLastPose(String? id) {
    lastPoseId = id;
    if (id == null) {
      _prefs.remove('lastPoseId');
    } else {
      _prefs.setString('lastPoseId', id);
    }
  }

  void setOnboarded() {
    onboarded = true;
    _prefs.setBool('onboarded', true);
    notifyListeners();
  }
}
