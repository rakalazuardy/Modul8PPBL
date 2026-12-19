
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/pembacaan_sensor.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'aiot_bencana.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pembacaan_sensor (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            jenis_sensor TEXT NOT NULL,
            nilai REAL NOT NULL,
            lokasi_pos TEXT NOT NULL,
            waktu TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // CREATE: Menambahkan pembacaan sensor
  Future<int> tambahPembacaan(PembacaanSensor data) async {
    final db = await database;

    return await db.insert(
      'pembacaan_sensor',
      data.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // READ: Mengambil seluruh riwayat, terbaru di urutan pertama
  Future<List<PembacaanSensor>> ambilSemuaPembacaan() async {
    final db = await database;

    final hasil = await db.query(
      'pembacaan_sensor',
      orderBy: 'waktu DESC, id DESC',
    );

    return hasil.map((map) => PembacaanSensor.fromMap(map)).toList();
  }

  // READ: Mengambil pembacaan terbaru dari setiap jenis sensor
  Future<List<PembacaanSensor>> ambilPembacaanTerbaruPerJenis() async {
    final db = await database;

    final hasil = await db.rawQuery('''
      SELECT p.*
      FROM pembacaan_sensor p
      WHERE p.id = (
        SELECT p2.id
        FROM pembacaan_sensor p2
        WHERE p2.jenis_sensor = p.jenis_sensor
        ORDER BY p2.waktu DESC, p2.id DESC
        LIMIT 1
      )
      ORDER BY p.waktu DESC, p.id DESC
    ''');

    return hasil.map((map) => PembacaanSensor.fromMap(map)).toList();
  }

  /// Menghitung status siaga ('Aman', 'Waspada', 'Siaga') dari daftar
  /// pembacaan terbaru per jenis sensor.
  static String hitungStatusSiaga(List<PembacaanSensor> dataTerbaru) {
    int tingkatBahaya = 0;

    for (final data in dataTerbaru) {
      int tingkat = 0;

      switch (data.jenisSensor) {
        case 'ketinggian_air':
          if (data.nilai >= 150) {
            tingkat = 2;
          } else if (data.nilai >= 100) {
            tingkat = 1;
          }
          break;

        case 'pergeseran_tanah':
          if (data.nilai >= 10) {
            tingkat = 2;
          } else if (data.nilai >= 5) {
            tingkat = 1;
          }
          break;

        case 'curah_hujan':
          if (data.nilai >= 50) {
            tingkat = 2;
          } else if (data.nilai >= 20) {
            tingkat = 1;
          }
          break;
      }

      if (tingkat > tingkatBahaya) {
        tingkatBahaya = tingkat;
      }
    }

    if (tingkatBahaya == 2) return 'Siaga';
    if (tingkatBahaya == 1) return 'Waspada';
    return 'Aman';
  }

  /// Mengambil status siaga langsung berdasarkan pembacaan terbaru per jenis
  /// sensor yang tersimpan di SQLite.
  Future<String> ambilStatusSiaga() async {
    final dataTerbaru = await ambilPembacaanTerbaruPerJenis();
    return hitungStatusSiaga(dataTerbaru);
  }

  // UPDATE: Mengubah satu pembacaan berdasarkan ID
  Future<int> ubahPembacaan(int id, double nilaiBaru) async {
    final db = await database;

    return await db.update(
      'pembacaan_sensor',
      {'nilai': nilaiBaru},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE: Menghapus satu pembacaan berdasarkan ID
  Future<int> hapusPembacaan(int id) async {
    final db = await database;

    return await db.delete(
      'pembacaan_sensor',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menutup koneksi database aktif (berguna untuk pengujian persistensi).
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
