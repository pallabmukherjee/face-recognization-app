import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../services/database_helper.dart';
import '../models/face_record.dart';
import '../services/face_recognition_service.dart';
import '../utils/camera_utils.dart';

class RecognizeFaceScreen extends StatefulWidget {
  const RecognizeFaceScreen({super.key});

  @override
  State<RecognizeFaceScreen> createState() => _RecognizeFaceScreenState();
}

class _RecognizeFaceScreenState extends State<RecognizeFaceScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = -1;
  bool _isInitializing = true;
  bool _isProcessingFrame = false;

  final DatabaseHelper _dbHelper = DatabaseHelper();
  final FaceRecognitionService _recognitionService = FaceRecognitionService();
  
  List<FaceRecord> _registeredFaces = [];
  FaceRecord? _matchedFace;
  String _instruction = 'Initializing...';
  Color _overlayColor = Colors.white;

  // Liveness State
  bool _faceFound = false;
  bool _eyesOpenPreviously = true;
  bool _hasBlinked = false; // Liveness confirmed if true

  // Stricter Threshold
  final double _threshold = 0.08; 

  @override
  void initState() {
    super.initState();
    _loadDataAndInitCamera();
  }

  Future<void> _loadDataAndInitCamera() async {
    _registeredFaces = await _dbHelper.getFaces();
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        _selectedCameraIndex = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
        );
        if (_selectedCameraIndex == -1) _selectedCameraIndex = 0;
        await _startCamera();
      } else {
        setState(() => _instruction = 'No cameras found');
      }
    } catch (e) {
      setState(() => _instruction = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  Future<void> _startCamera() async {
    if (_controller != null) await _controller!.dispose();

    final camera = _cameras[_selectedCameraIndex];
    _controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid 
          ? ImageFormatGroup.nv21 
          : ImageFormatGroup.bgra8888,
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _instruction = 'Place face in the box';
          _matchedFace = null;
          _hasBlinked = false;
        });
        _startScanning();
      }
    } catch (e) {
      if (mounted) setState(() => _instruction = 'Camera error: $e');
    }
  }

  void _startScanning() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    
    _controller!.startImageStream((CameraImage image) async {
      if (_isProcessingFrame || _matchedFace != null) return;
      _isProcessingFrame = true;

      try {
        await _processFrame(image);
      } catch (e) {
        debugPrint('Error: $e');
      } finally {
        _isProcessingFrame = false;
      }
    });
  }

  Future<void> _processFrame(CameraImage image) async {
    final inputImage = CameraUtils.inputImageFromCameraImage(
      image: image,
      camera: _cameras[_selectedCameraIndex],
      sensorOrientation: _cameras[_selectedCameraIndex].sensorOrientation,
      deviceOrientation: DeviceOrientation.portraitUp,
    );

    if (inputImage == null) return;

    final face = await _recognitionService.detectFace(inputImage);
    
    if (!mounted) return;

    if (face == null) {
      setState(() {
        _instruction = 'Place face in the box';
        _overlayColor = Colors.white;
        _faceFound = false;
        _hasBlinked = false;
      });
      return;
    }

    // 1. Check if Face is Centered (Simple Bounding Box Check)
    // We assume image size is roughly screen size ratio. 
    // Normalized coordinates are safer if InputImage metadata was perfect, 
    // but here we check if bounding box is reasonably large and central.
    // For simplicity, we just check if it's "close enough".
    // Actually, let's just use the liveness check as the gate.

    // 2. Liveness Check (Blink Detection)
    final leftOpen = face.leftEyeOpenProbability ?? 1.0;
    final rightOpen = face.rightEyeOpenProbability ?? 1.0;
    final isEyesClosed = leftOpen < 0.1 && rightOpen < 0.1;
    final isEyesOpen = leftOpen > 0.8 && rightOpen > 0.8;

    if (!_hasBlinked) {
      setState(() {
         _faceFound = true;
         _overlayColor = Colors.yellow;
         _instruction = 'Please Blink to verify';
      });

      if (_eyesOpenPreviously && isEyesClosed) {
         // Started blink
         _eyesOpenPreviously = false;
      } else if (!_eyesOpenPreviously && isEyesOpen) {
         // Finished blink
         _hasBlinked = true;
         _eyesOpenPreviously = true;
      } else {
        _eyesOpenPreviously = isEyesOpen;
      }
      return; // Wait for blink completion
    }

    // 3. Recognition (Only after blink)
    setState(() {
       _instruction = 'Processing...';
       _overlayColor = Colors.blue;
    });

    final inputEmbedding = _recognitionService.calculateGeometricEmbedding(face);
    if (inputEmbedding != null && _registeredFaces.isNotEmpty) {
       FaceRecord? bestMatch;
       double minDistance = double.infinity;

       for (final rFace in _registeredFaces) {
         if (rFace.embedding != null) {
           final distance = _recognitionService.calculateDistance(inputEmbedding, rFace.embedding!);
           if (distance < minDistance) {
             minDistance = distance;
             bestMatch = rFace;
           }
         }
       }

       if (bestMatch != null && minDistance < _threshold) {
         await _controller!.stopImageStream();
         if (mounted) {
           setState(() {
             _matchedFace = bestMatch;
             _instruction = 'MATCHED: ${bestMatch!.name} (Distance: ${minDistance.toStringAsFixed(4)})';
             _overlayColor = Colors.green;
           });
         }
       } else {
         // Debug print to understand distances
         debugPrint('Recognition attempt: minDistance = ${minDistance.toStringAsFixed(4)}, threshold = ${_threshold.toStringAsFixed(4)}');
         // Unknown
         setState(() {
           _instruction = 'Unknown Face';
           _overlayColor = Colors.red;
           _hasBlinked = false; // Reset to try again
         });
         await Future.delayed(const Duration(seconds: 1)); // Delay to show "Unknown"
       }
    }
  }

  Future<void> _toggleCamera() async {
    if (_cameras.length < 2) return;
    setState(() {
      _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
      _matchedFace = null;
      _instruction = 'Switching...';
    });
    await _startCamera();
  }

  Future<void> _restartScan() async {
    setState(() {
      _matchedFace = null;
      _hasBlinked = false;
      _instruction = 'Place face in the box';
      _overlayColor = Colors.white;
    });
    _startScanning();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _recognitionService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Camera
          if (_controller != null && _controller!.value.isInitialized)
             SizedBox.expand(child: CameraPreview(_controller!))
          else
             const Center(child: CircularProgressIndicator()),

          // Overlay Box (Guide)
          Positioned.fill(
            child: CustomPaint(
              painter: FaceOverlayPainter(color: _overlayColor),
            ),
          ),

          // Top Controls
          Positioned(
            top: 40,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.cameraswitch, color: Colors.white, size: 30),
              onPressed: _toggleCamera,
            ),
          ),

          // Bottom Instruction Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _instruction,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _overlayColor == Colors.white ? Colors.black : _overlayColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (_matchedFace != null) ...[
                    CircleAvatar(
                      radius: 40,
                      backgroundImage: FileImage(File(_matchedFace!.imagePath)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Gender: ${_matchedFace!.gender}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _restartScan,
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                      child: const Text('Scan Again'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Painter for the bounding box
class FaceOverlayPainter extends CustomPainter {
  final Color color;
  FaceOverlayPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    final width = size.width * 0.7;
    final height = width * 1.3; // Portrait ratio
    final left = (size.width - width) / 2;
    final top = (size.height - height) / 3;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, width, height),
      const Radius.circular(20),
    );

    canvas.drawRRect(rect, paint);
  }

  @override
  bool shouldRepaint(FaceOverlayPainter oldDelegate) => oldDelegate.color != color;
}