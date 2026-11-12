import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

const _orientations = {
  DeviceOrientation.portraitUp: 0,
  DeviceOrientation.landscapeLeft: 90,
  DeviceOrientation.portraitDown: 180,
  DeviceOrientation.landscapeRight: 270,
};

/// Converts a camera stream frame into an ML Kit [InputImage].
/// Based on the official google_mlkit_commons example.
InputImage? inputImageFromCameraImage(
  CameraImage image,
  CameraController controller,
  CameraDescription camera,
) {
  final sensorOrientation = camera.sensorOrientation;
  InputImageRotation? rotation;
  if (Platform.isIOS) {
    rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
  } else if (Platform.isAndroid) {
    var comp = _orientations[controller.value.deviceOrientation];
    if (comp == null) return null;
    if (camera.lensDirection == CameraLensDirection.front) {
      comp = (sensorOrientation + comp) % 360;
    } else {
      comp = (sensorOrientation - comp + 360) % 360;
    }
    rotation = InputImageRotationValue.fromRawValue(comp);
  }
  if (rotation == null) return null;

  // Android: some devices / CameraX versions deliver 3-plane YUV_420_888
  // even when NV21 is requested, so convert it ourselves.
  if (Platform.isAndroid && image.planes.length == 3) {
    return InputImage.fromBytes(
      bytes: _yuv420ToNv21(image),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.width,
      ),
    );
  }

  final format = InputImageFormatValue.fromRawValue(image.format.raw as int);
  if (format == null ||
      (Platform.isAndroid && format != InputImageFormat.nv21) ||
      (Platform.isIOS && format != InputImageFormat.bgra8888)) {
    return null;
  }
  if (image.planes.length != 1) return null;
  final plane = image.planes.first;
  return InputImage.fromBytes(
    bytes: plane.bytes,
    metadata: InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: format,
      bytesPerRow: plane.bytesPerRow,
    ),
  );
}

Uint8List _yuv420ToNv21(CameraImage image) {
  final w = image.width, h = image.height;
  final y = image.planes[0], u = image.planes[1], v = image.planes[2];
  final out = Uint8List(w * h + 2 * (w ~/ 2) * (h ~/ 2));
  var i = 0;
  for (var row = 0; row < h; row++) {
    out.setRange(i, i + w, y.bytes, row * y.bytesPerRow);
    i += w;
  }
  final uStride = u.bytesPerPixel ?? 1;
  final vStride = v.bytesPerPixel ?? 1;
  for (var row = 0; row < h ~/ 2; row++) {
    for (var col = 0; col < w ~/ 2; col++) {
      out[i++] = v.bytes[row * v.bytesPerRow + col * vStride];
      out[i++] = u.bytes[row * u.bytesPerRow + col * uStride];
    }
  }
  return out;
}
