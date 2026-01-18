import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class CameraUtils {
  static InputImage? inputImageFromCameraImage({
    required CameraImage image,
    required CameraDescription camera,
    required int sensorOrientation,
    required DeviceOrientation deviceOrientation,
  }) {
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    
    // Validate format
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
          // On Android, the camera package (camerax) might return yuv420.
          // We need to handle planes manually if format is not directly supported or inferred.
          // However, typical flutter camera usage often just works if we construct bytes correctly.
          if (Platform.isAndroid && image.format.group == ImageFormatGroup.yuv420) {
             // Continue, usually this is fine.
          } else if (Platform.isIOS && image.format.group == ImageFormatGroup.bgra8888) {
             // Continue
          } else {
             return null;
          }
    }

    // concat planes
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final Size imageSize = Size(image.width.toDouble(), image.height.toDouble());

    final InputImageRotation imageRotation = _inputImageRotation(
      sensorOrientation,
      deviceOrientation,
      camera,
    );

    final InputImageMetadata metadata = InputImageMetadata(
      size: imageSize,
      rotation: imageRotation,
      format: format ?? InputImageFormat.nv21, // Fallback
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(bytes: bytes, metadata: metadata);
  }

  static InputImageRotation _inputImageRotation(
    int sensorOrientation,
    DeviceOrientation deviceOrientation,
    CameraDescription camera,
  ) {
    const Map<DeviceOrientation, int> deviceOrientations = {
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270,
    };

    int deviceRotation = deviceOrientations[deviceOrientation] ?? 0;
    int rotationCompensation;

    if (camera.lensDirection == CameraLensDirection.front) {
      rotationCompensation = (sensorOrientation + deviceRotation) % 360;
    } else {
      rotationCompensation = (sensorOrientation - deviceRotation + 360) % 360;
    }

    return InputImageRotationValue.fromRawValue(rotationCompensation) ??
        InputImageRotation.rotation0deg;
  }
}
