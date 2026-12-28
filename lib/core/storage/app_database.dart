import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Future<void> clearAll() async {
    final databasePath = join(await getDatabasesPath(), 'lms_student.db');
    await deleteDatabase(databasePath);
  }
}