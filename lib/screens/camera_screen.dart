import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/pose.dart';
import '../services/pose_matcher.dart';
import '../services/pose_repository.dart';
import '../services/settings_service.dart';
import '../theme.dart';
import '../utils/camera_input_image.dart';
import '../widgets/camera_widgets.dart';
import 'library_screen.dart';
import 'photo_preview_screen.dart';
import 'settings_sheet.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  // Camera
  List<CameraDescription> _cameras = const [];
  int _camIndex = 0;
  CameraController? _controller;
  String? _cameraError;
  double _minZoom = 1, _maxZoom = 1, _zoom = 1, _baseZoom = 1;
  FlashMode _flash = FlashMode.off;
  int _timerSeconds = 0; // 0, 3, 10
  int? _countdown;
  Timer? _countdownTimer;
  bool _capturing = false;
  bool _flashAnim = false;
  String? _lastPhoto;

  // Reference pose
  PoseItem? _pose;
  double _opacity = 0.5;
  bool _flipped = false;

  // Smart match
  final _refCache = ReferencePoseCache();
  PoseDetector? _detector;
  PoseAngles? _refAngles;
  bool _analyzingRef = false;
  bool _processing = false;
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  double? _score;
  String? _hint;
  DateTime? _holdStart;
  DateTime _lastAutoShot = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCameras();
    WidgetsBinding.instance.addPostFrameCallback((_) => _restoreLastPose());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _controller?.dispose();
    _detector?.close();
    _refCache.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (state == AppLifecycleState.inactive) {
      if (c == null || !c.value.isInitialized) return;
      _controller = null;
      setState(() {});
      c.dispose();
    } else if (state == AppLifecycleState.resumed) {
      if (_controller == null && _cameras.isNotEmpty) _startCamera();
    }
  }

  // ------------------------------------------------------------- camera

  Future<void> _initCameras() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _cameraError = 'No camera found on this device.');
        return;
      }
      final back = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _camIndex = back < 0 ? 0 : back;
      await _startCamera();
    } on CameraException catch (e) {
      setState(() => _cameraError = e.description ?? e.code);
    }
  }

  Future<void> _startCamera() async {
    final old = _controller;
    _controller = null;
    if (mounted) setState(() {});
    await old?.dispose();

    final controller = CameraController(
      _cameras[_camIndex],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup:
          Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
    );
    try {
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      _minZoom = await controller.getMinZoomLevel();
      _maxZoom = (await controller.getMaxZoomLevel()).clamp(_minZoom, 10.0).toDouble();
      _zoom = _minZoom;
      try {
        await controller.setFlashMode(_flash);
      } catch (_) {}
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _cameraError = null;
      });
      _syncStream();
    } on CameraException catch (e) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _cameraError = e.code == 'CameraAccessDenied' ||
                e.code == 'CameraAccessDeniedWithoutPrompt' ||
                e.code == 'CameraAccessRestricted'
            ? 'Camera access is off. Allow camera permission for ${AppConfig.appName} in your phone settings.'
            : (e.description ?? e.code);
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final current = _cameras[_camIndex].lensDirection;
    final next = _cameras.indexWhere((c) => c.lensDirection != current);
    _camIndex = next < 0 ? (_camIndex + 1) % _cameras.length : next;
    await _startCamera();
  }

  Future<void> _cycleFlash() async {
    const order = [FlashMode.off, FlashMode.auto, FlashMode.always];
    final next = order[(order.indexOf(_flash) + 1) % order.length];
    try {
      await _controller?.setFlashMode(next);
      setState(() => _flash = next);
    } catch (_) {
      _toast('Flash not available on this camera');
    }
  }

  void _cycleTimer() {
    setState(() => _timerSeconds = _timerSeconds == 0 ? 3 : (_timerSeconds == 3 ? 10 : 0));
  }

  Future<void> _setZoom(double z) async {
    final v = z.clamp(_minZoom, _maxZoom).toDouble();
    setState(() => _zoom = v);
    try {
      await _controller?.setZoomLevel(v);
    } catch (_) {}
  }

  Future<void> _focusAt(TapUpDetails d, BoxConstraints c) async {
    final ctrl = _controller;
    if (ctrl == null) return;
    final p = Offset(d.localPosition.dx / c.maxWidth, d.localPosition.dy / c.maxHeight);
    try {
      await ctrl.setFocusPoint(p);
      await ctrl.setExposurePoint(p);
    } catch (_) {}
  }

  // ------------------------------------------------------------ capture

  void _onShutter() {
    if (_countdown != null) {
      _countdownTimer?.cancel();
      setState(() => _countdown = null);
      return;
    }
    if (_timerSeconds == 0) {
      _capture();
      return;
    }
    setState(() => _countdown = _timerSeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = (_countdown ?? 1) - 1;
      if (left <= 0) {
        t.cancel();
        setState(() => _countdown = null);
        _capture();
      } else {
        setState(() => _countdown = left);
      }
    });
  }

  Future<void> _capture({bool auto = false}) async {
    final ctrl = _controller;
    if (_capturing || ctrl == null || !ctrl.value.isInitialized) return;
    _capturing = true;
    HapticFeedback.mediumImpact();
    try {
      if (ctrl.value.isStreamingImages) await ctrl.stopImageStream();
      final shot = await ctrl.takePicture();
      setState(() => _flashAnim = true);
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) setState(() => _flashAnim = false);
      });
      await _saveToGallery(shot.path);
      setState(() => _lastPhoto = shot.path);
      if (auto) _toast('Nailed it! Saved to gallery ✨');
    } catch (e) {
      _toast('Could not take photo: $e');
    } finally {
      _capturing = false;
      _syncStream();
    }
  }

  Future<void> _saveToGallery(String path) async {
    try {
      if (!await Gal.hasAccess(toAlbum: true)) {
        if (!await Gal.requestAccess(toAlbum: true)) {
          _toast('Allow photo access to save your shots');
          return;
        }
      }
      await Gal.putImage(path, album: AppConfig.appName);
    } on GalException catch (e) {
      _toast('Save failed: ${e.type.message}');
    }
  }

  // --------------------------------------------------------- pose overlay

  Future<void> _restoreLastPose() async {
    final settings = context.read<SettingsService>();
    final repo = context.read<PoseRepository>();
    final id = settings.lastPoseId;
    if (id == null) return;
    final pose = repo.byId(id);
    if (pose != null) _setPose(pose);
  }

  /// One tap: pick any photo from the gallery and use it as the reference.
  Future<void> _pickFromGallery() async {
    final settings = context.read<SettingsService>();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 90,
    );
    if (picked == null) return;
    // Keep a copy so it also shows up under Poses → My photos.
    final dir = await getApplicationDocumentsDirectory();
    final dest = File('${dir.path}/custom_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(picked.path).copy(dest.path);
    if (!mounted) return;
    settings.addCustomPhoto(dest.path);
    _setPose(PoseItem.custom(dest.path));
  }

  Future<void> _openLibrary() async {
    final picked = await Navigator.of(context).push<PoseItem>(
      MaterialPageRoute(builder: (_) => const LibraryScreen()),
    );
    if (picked != null && mounted) _setPose(picked);
  }

  Future<void> _setPose(PoseItem? pose) async {
    setState(() {
      _pose = pose;
      _refAngles = null;
      _score = null;
      _hint = null;
      _holdStart = null;
      _flipped = false;
    });
    context.read<SettingsService>().setLastPose(pose?.isCustom == true ? null : pose?.id);
    if (pose == null) {
      _syncStream();
      return;
    }
    setState(() => _analyzingRef = true);
    final angles = await _refCache.anglesFor(pose);
    if (!mounted || _pose?.id != pose.id) return;
    setState(() {
      _refAngles = angles;
      _analyzingRef = false;
    });
    _syncStream();
  }

  // --------------------------------------------------------- smart match

  bool get _wantStream =>
      _pose != null &&
      _refAngles != null &&
      context.read<SettingsService>().smartMatch &&
      !_capturing;

  Future<void> _syncStream() async {
    if (!mounted) return;
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    try {
      if (_wantStream && !ctrl.value.isStreamingImages) {
        _detector ??= PoseDetector(
          options: PoseDetectorOptions(
            mode: PoseDetectionMode.stream,
            model: PoseDetectionModel.base,
          ),
        );
        await ctrl.startImageStream(_onFrame);
      } else if (!_wantStream && ctrl.value.isStreamingImages) {
        await ctrl.stopImageStream();
        if (mounted) setState(() => _score = null);
      }
    } catch (e) {
      debugPrint('Image stream error: $e');
    }
  }

  void _onFrame(CameraImage img) {
    final ref = _refAngles;
    final ctrl = _controller;
    if (_processing || ref == null || ctrl == null || _detector == null) return;
    final now = DateTime.now();
    if (now.difference(_lastFrame) < const Duration(milliseconds: 120)) return;
    _lastFrame = now;
    final input = inputImageFromCameraImage(img, ctrl, _cameras[_camIndex]);
    if (input == null) return;
    _processing = true;
    _detector!.processImage(input).then((poses) {
      if (!mounted) return;
      MatchResult? result;
      if (poses.isNotEmpty) {
        final live = PoseAngles.fromPose(poses.first);
        result = PoseMatcher.compare(live, ref);
      }
      setState(() {
        if (result == null) {
          _score = null;
          _hint = null;
        } else {
          _score = _score == null ? result.score : _score! * 0.5 + result.score * 0.5;
          _hint = result.hint;
        }
      });
      _checkAutoCapture();
    }).catchError((Object e) {
      debugPrint('Pose detection failed: $e');
    }).whenComplete(() => _processing = false);
  }

  void _checkAutoCapture() {
    final settings = context.read<SettingsService>();
    final s = _score;
    if (!settings.autoCapture || s == null || _countdown != null || _capturing) {
      _holdStart = null;
      return;
    }
    final now = DateTime.now();
    if (s >= settings.matchThreshold) {
      _holdStart ??= now;
      if (now.difference(_holdStart!) >= AppConfig.autoCaptureHold &&
          now.difference(_lastAutoShot) > const Duration(seconds: 4)) {
        _lastAutoShot = now;
        _holdStart = null;
        _capture(auto: true);
      }
    } else {
      _holdStart = null;
    }
  }

  // --------------------------------------------------------------- misc

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  Future<void> _openSettings() async {
    await showSettingsSheet(context);
    _syncStream(); // smart match may have been toggled
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final ctrl = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview (cover) + tap to focus + pinch to zoom
          if (ctrl != null && ctrl.value.isInitialized)
            LayoutBuilder(
              builder: (context, c) => GestureDetector(
                onTapUp: (d) => _focusAt(d, c),
                onScaleStart: (_) => _baseZoom = _zoom,
                onScaleUpdate: (d) {
                  if (d.pointerCount > 1) _setZoom(_baseZoom * d.scale);
                },
                child: ClipRect(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: ctrl.value.previewSize?.height ?? c.maxWidth,
                      height: ctrl.value.previewSize?.width ?? c.maxHeight,
                      child: CameraPreview(ctrl),
                    ),
                  ),
                ),
              ),
            )
          else
            _CameraPlaceholder(error: _cameraError, onRetry: _initCameras),

          if (settings.showGrid) const GridOverlay(),
          if (settings.showLevel) const LevelIndicator(),

          // Reference pose overlay
          if (_pose != null)
            Positioned.fill(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(top: 60, bottom: 150),
                  child: PoseOverlay(
                    pose: _pose!,
                    opacity: _opacity,
                    flipped: _flipped,
                    onClose: () => _setPose(null),
                  ),
                ),
              ),
            )
          else if (ctrl != null)
            Center(child: _PickPosePrompt(onLibrary: _openLibrary, onGallery: _pickFromGallery)),

          // Shutter flash
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _flashAnim ? 0.8 : 0,
              duration: const Duration(milliseconds: 100),
              child: Container(color: Colors.white),
            ),
          ),

          // Countdown
          if (_countdown != null)
            IgnorePointer(
              child: Center(
                child: Text('$_countdown',
                    style: const TextStyle(
                        fontSize: 120,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 16, color: Colors.black54)])),
              ),
            ),

          SafeArea(
            child: Column(
              children: [
                // ---------------- top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Row(
                    children: [
                      GlassButton(
                        icon: _flash == FlashMode.off
                            ? Icons.flash_off_rounded
                            : _flash == FlashMode.auto
                                ? Icons.flash_auto_rounded
                                : Icons.flash_on_rounded,
                        size: 40,
                        onTap: _cycleFlash,
                      ),
                      const SizedBox(width: 10),
                      GlassButton(
                        icon: Icons.timer_outlined,
                        size: 40,
                        active: _timerSeconds > 0,
                        label: _timerSeconds > 0 ? '${_timerSeconds}s' : null,
                        onTap: _cycleTimer,
                      ),
                      const SizedBox(width: 10),
                      GlassButton(
                        icon: Icons.add_photo_alternate_rounded,
                        size: 40,
                        onTap: _pickFromGallery,
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: Brand.gradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          AppConfig.appName,
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_pose != null && settings.smartMatch && (_analyzingRef || _refAngles != null))
                  MatchBadge(
                    score: _score,
                    hint: _hint,
                    locked: false,
                    analyzing: _analyzingRef,
                  ),
                const Spacer(),
                // ---------------- zoom
                if (ctrl != null)
                  ZoomBar(zoom: _zoom, min: _minZoom, max: _maxZoom, onChanged: _setZoom),
                const SizedBox(height: 14),
                // ---------------- bottom bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    children: [
                      _LastPhotoThumb(
                        path: _lastPhoto,
                        onTap: _lastPhoto == null
                            ? null
                            : () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => PhotoPreviewScreen(path: _lastPhoto!))),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: Row(
                          children: [
                            GlassButton(
                                icon: Icons.photo_library_rounded,
                                onTap: _openLibrary,
                                size: 46),
                            const SizedBox(width: 14),
                            _ShutterButton(
                              onTap: _onShutter,
                              counting: _countdown != null,
                            ),
                            const SizedBox(width: 14),
                            GlassButton(
                                icon: Icons.settings_rounded,
                                onTap: _openSettings,
                                size: 46),
                          ],
                        ),
                      ),
                      const Spacer(),
                      GlassButton(
                          icon: Icons.cameraswitch_rounded,
                          onTap: _switchCamera,
                          size: 46),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Right rail: opacity + mirror (only with a pose)
          if (_pose != null)
            Positioned(
              right: 12,
              top: 0,
              bottom: 0,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OpacitySlider(
                      value: _opacity,
                      onChanged: (v) => setState(() => _opacity = v),
                    ),
                    const SizedBox(height: 12),
                    GlassButton(
                      icon: Icons.flip_rounded,
                      active: _flipped,
                      onTap: () => setState(() => _flipped = !_flipped),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.onTap, required this.counting});
  final VoidCallback onTap;
  final bool counting;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 70,
        height: 70,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: counting ? Brand.coral : Colors.white,
          ),
          child: counting
              ? const Icon(Icons.stop_rounded, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}

class _LastPhotoThumb extends StatelessWidget {
  const _LastPhotoThumb({required this.path, required this.onTap});
  final String? path;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white54),
          image: path == null
              ? null
              : DecorationImage(image: FileImage(File(path!)), fit: BoxFit.cover),
        ),
      ),
    );
  }
}

class _PickPosePrompt extends StatelessWidget {
  const _PickPosePrompt({required this.onLibrary, required this.onGallery});
  final VoidCallback onLibrary;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.accessibility_new_rounded, color: Colors.white, size: 36),
          const SizedBox(height: 8),
          const Text('Pick a pose to copy',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 2),
          const Text('It will float over your camera',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 14),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                onPressed: onLibrary,
                style: FilledButton.styleFrom(backgroundColor: Brand.coral),
                icon: const Icon(Icons.collections_rounded, size: 18),
                label: const Text('Pose library'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onGallery,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                icon: const Icon(Icons.photo_rounded, size: 18),
                label: const Text('My gallery'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CameraPlaceholder extends StatelessWidget {
  const _CameraPlaceholder({required this.error, required this.onRetry});
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error == null) {
      return const Center(child: CircularProgressIndicator(color: Brand.coral));
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_rounded, color: Brand.textDim, size: 48),
            const SizedBox(height: 12),
            Text(error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Brand.textDim)),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
