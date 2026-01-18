import 'dart:io';
import 'package:flutter/material.dart';
import '../services/database_helper.dart';
import '../models/face_record.dart';
import 'face_form_screen.dart';

class RegisteredFacesScreen extends StatefulWidget {
  const RegisteredFacesScreen({super.key});

  @override
  State<RegisteredFacesScreen> createState() => _RegisteredFacesScreenState();
}

class _RegisteredFacesScreenState extends State<RegisteredFacesScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<FaceRecord> _faces = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFaces();
  }

  Future<void> _loadFaces() async {
    setState(() => _isLoading = true);
    final faces = await _dbHelper.getFaces();
    setState(() {
      _faces = faces;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registered Faces')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _faces.isEmpty
              ? const Center(child: Text('No faces registered yet.'))
              : ListView.builder(
                  itemCount: _faces.length,
                  itemBuilder: (context, index) {
                    final face = _faces[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: FileImage(File(face.imagePath)),
                      ),
                      title: Text(face.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(face.gender),
                          if (face.embedding == null)
                            const Text(
                              'Update required for recognition',
                              style: TextStyle(color: Colors.red, fontSize: 12),
                            ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => FaceFormScreen(face: face),
                                ),
                              );
                              _loadFaces();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              await _dbHelper.deleteFace(face.id!);
                              _loadFaces();
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FaceFormScreen()),
          );
          _loadFaces();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}