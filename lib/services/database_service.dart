import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:bcrypt/bcrypt.dart';

class DatabaseService {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await openDatabase(
      join(await getDatabasesPath(), 'valuedge.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            password TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  static Future<int> registerUser(
    String name,
    String email,
    String password,
  ) async {
    final db = await database;

    String hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

    return await db.insert('users', {
      'name': name,
      'email': email,
      'password': hashedPassword,
    });
  }

  static Future<Map<String, dynamic>?> loginUser(
    String email,
    String password,
  ) async {
    final db = await database;

    final users = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (users.isEmpty) {
      return null;
    }

    final user = users.first;

    bool isPasswordCorrect = BCrypt.checkpw(
      password,
      user['password'] as String,
    );

    if (isPasswordCorrect) {
      return {'id': user['id'], 'name': user['name'], 'email': user['email']};
    }

    return null;
  }
}
