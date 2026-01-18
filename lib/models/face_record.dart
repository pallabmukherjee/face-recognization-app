class FaceRecord {
  final int? id;
  final String name;
  final String gender;
  final String imagePath;
  final List<double>? embedding;

  FaceRecord({
    this.id,
    required this.name,
    required this.gender,
    required this.imagePath,
    this.embedding,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gender': gender,
      'imagePath': imagePath,
      'embedding': embedding?.join(','),
    };
  }

  factory FaceRecord.fromMap(Map<String, dynamic> map) {
    return FaceRecord(
      id: map['id'],
      name: map['name'],
      gender: map['gender'],
      imagePath: map['imagePath'],
      embedding: map['embedding'] != null
          ? (map['embedding'] as String)
              .split(',')
              .map((e) => double.tryParse(e) ?? 0.0)
              .toList()
          : null,
    );
  }
}
