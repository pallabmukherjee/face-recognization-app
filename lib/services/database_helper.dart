import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/face_record.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'face_records.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE faces(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        gender TEXT,
        imagePath TEXT,
        embedding TEXT
      )
    ''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE faces ADD COLUMN embedding TEXT');
    }
  }

  Future<int> insertFace(FaceRecord face) async {
    Database db = await database;
    return await db.insert('faces', face.toMap());
  }

  Future<List<FaceRecord>> getFaces() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query('faces');
    return List.generate(maps.length, (i) {
      return FaceRecord.fromMap(maps[i]);
    });
  }

  Future<int> updateFace(FaceRecord face) async {
    Database db = await database;
    return await db.update(
      'faces',
      face.toMap(),
      where: 'id = ?',
      whereArgs: [face.id],
    );
  }

  Future<int> deleteFace(int id) async {
    Database db = await database;
    return await db.delete(
      'faces',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
