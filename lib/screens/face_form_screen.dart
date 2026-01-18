import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../services/database_helper.dart';
import '../models/face_record.dart';
import '../services/face_recognition_service.dart';

class FaceFormScreen extends StatefulWidget {
  final FaceRecord? face;
  const FaceFormScreen({super.key, this.face});

  @override
  State<FaceFormScreen> createState() => _FaceFormScreenState();
}

class _FaceFormScreenState extends State<FaceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _gender = 'Male';
  File? _image;
  final ImagePicker _picker = ImagePicker();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final FaceRecognitionService _recognitionService = FaceRecognitionService();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    if (widget.face != null) {
      _nameController.text = widget.face!.name;
      _gender = widget.face!.gender;
      _image = File(widget.face!.imagePath);
    }
  }

  @override
  void dispose() {
    _recognitionService.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate() && _image != null) {
      setState(() {
        _isProcessing = true;
      });

      try {
        // Generate embedding
        final inputImage = InputImage.fromFile(_image!);
        final embedding = await _recognitionService.getFaceEmbedding(inputImage);

        if (embedding == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No face detected or face too unclear. Please try again.')),
            );
          }
          setState(() {
            _isProcessing = false;
          });
          return;
        }

        final appDir = await getApplicationDocumentsDirectory();
        final fileName = path.basename(_image!.path);
        final savedImagePath = '${appDir.path}/$fileName';
        
        // Only copy if it's a new image (or different path)
        if (widget.face?.imagePath != _image!.path) {
             await _image!.copy(savedImagePath);
        }

        final face = FaceRecord(
          id: widget.face?.id,
          name: _nameController.text,
          gender: _gender,
          imagePath: savedImagePath,
          embedding: embedding,
        );

        if (widget.face == null) {
          await _dbHelper.insertFace(face);
        } else {
          await _dbHelper.updateFace(face);
        }

        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving face: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
        }
      }
    } else if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture or select an image')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.face == null ? 'Register Face' : 'Edit Face')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _isProcessing ? null : () => _showImageSourceActionSheet(context),
                child: Container(
                  height: 200,
                  width: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(100),
                    image: _image != null
                        ? DecorationImage(image: FileImage(_image!), fit: BoxFit.cover)
                        : null,
                  ),
                  child: _image == null
                      ? Icon(Icons.camera_alt, size: 50, color: Colors.grey[400])
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (value) => value!.isEmpty ? 'Please enter a name' : null,
                enabled: !_isProcessing,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _gender,
                decoration: const InputDecoration(labelText: 'Gender'),
                items: ['Male', 'Female', 'Other']
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: _isProcessing ? null : (value) => setState(() => _gender = value!),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isProcessing ? null : _save,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: _isProcessing 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImageSourceActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                _pickImage(ImageSource.gallery);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () {
                _pickImage(ImageSource.camera);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}