import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceRecognitionService {
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true, 
      enableClassification: true, // Needed for liveness (eyes/smile)
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  void dispose() {
    _faceDetector.close();
  }

  Future<Face?> detectFace(InputImage inputImage) async {
    final faces = await _faceDetector.processImage(inputImage);
    if (faces.isEmpty) return null;
    // Return the largest face (closest to camera)
    faces.sort((a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(a.boundingBox.width * a.boundingBox.height));
    return faces.first;
  }

  List<double>? calculateGeometricEmbedding(Face face) {
    final leftEye = face.landmarks[FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[FaceLandmarkType.rightEye];
    final noseBase = face.landmarks[FaceLandmarkType.noseBase];
    final leftMouth = face.landmarks[FaceLandmarkType.leftMouth];
    final rightMouth = face.landmarks[FaceLandmarkType.rightMouth];
    final bottomMouth = face.landmarks[FaceLandmarkType.bottomMouth];

    if (leftEye == null || rightEye == null || noseBase == null || 
        leftMouth == null || rightMouth == null || bottomMouth == null) {
      return null;
    }

    final pLeftEye = Point(leftEye.position.x, leftEye.position.y);
    final pRightEye = Point(rightEye.position.x, rightEye.position.y);
    final pNose = Point(noseBase.position.x, noseBase.position.y);
    final pLeftMouth = Point(leftMouth.position.x, leftMouth.position.y);
    final pRightMouth = Point(rightMouth.position.x, rightMouth.position.y);
    final pBottomMouth = Point(bottomMouth.position.x, bottomMouth.position.y);

    final double eyeDistance = pLeftEye.distanceTo(pRightEye);
    if (eyeDistance == 0) return null;

    final features = <double>[];
    features.add(pLeftEye.distanceTo(pNose) / eyeDistance);
    features.add(pRightEye.distanceTo(pNose) / eyeDistance);
    features.add(pNose.distanceTo(pLeftMouth) / eyeDistance);
    features.add(pNose.distanceTo(pRightMouth) / eyeDistance);
    features.add(pNose.distanceTo(pBottomMouth) / eyeDistance);
    features.add(pLeftMouth.distanceTo(pRightMouth) / eyeDistance);

    return features;
  }
  
  // Legacy wrapper for compatibility
  Future<List<double>?> getFaceEmbedding(InputImage inputImage) async {
    final face = await detectFace(inputImage);
    if (face == null) return null;
    return calculateGeometricEmbedding(face);
  }

  double calculateDistance(List<double> embedding1, List<double> embedding2) {
    if (embedding1.length != embedding2.length) return double.infinity;

    double sumString = 0;
    for (int i = 0; i < embedding1.length; i++) {
      final diff = embedding1[i] - embedding2[i];
      sumString += diff * diff;
    }
    return sqrt(sumString);
  }
}