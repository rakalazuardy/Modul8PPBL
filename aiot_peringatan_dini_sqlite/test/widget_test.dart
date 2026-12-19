import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aiot_peringatan_dini_sqlite/cubit/sensor_cubit.dart';
import 'package:aiot_peringatan_dini_sqlite/db/database_helper.dart';
import 'package:aiot_peringatan_dini_sqlite/main.dart';
import 'package:aiot_peringatan_dini_sqlite/models/pembacaan_sensor.dart';
import 'package:aiot_peringatan_dini_sqlite/pages/riwayat_sensor_page.dart';
import 'package:aiot_peringatan_dini_sqlite/widgets/status_badge.dart';

Future<void> _resetDatabase() async {
  await DatabaseHelper.instance.close();
  final dbPath = p.join(await getDatabasesPath(), 'aiot_bencana.db');
  await databaseFactory.deleteDatabase(dbPath);
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump();
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await _resetDatabase();
  });

  tearDownAll(() async {
    await _resetDatabase();
  });

  group('Model PembacaanSensor & DatabaseHelper CRUD', () {
    test('toMap dan fromMap memetakan seluruh kolom tabel pembacaan_sensor', () {
      const model = PembacaanSensor(
        id: 7,
        jenisSensor: 'ketinggian_air',
        nilai: 125.5,
        lokasiPos: 'Pos Sungai Cikapundung',
        waktu: '2026-09-01T10:00:00.000',
      );

      final map = model.toMap();
      expect(map, {
        'id': 7,
        'jenis_sensor': 'ketinggian_air',
        'nilai': 125.5,
        'lokasi_pos': 'Pos Sungai Cikapundung',
        'waktu': '2026-09-01T10:00:00.000',
      });

      final restored = PembacaanSensor.fromMap(map);
      expect(restored.id, 7);
      expect(restored.jenisSensor, 'ketinggian_air');
      expect(restored.nilai, 125.5);
      expect(restored.lokasiPos, 'Pos Sungai Cikapundung');
      expect(restored.waktu, '2026-09-01T10:00:00.000');
    });

    test('Create & Read mengurutkan data terbaru di urutan pertama', () async {
      final db = DatabaseHelper.instance;
      expect(identical(db, DatabaseHelper.instance), isTrue);

      await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'ketinggian_air',
          nilai: 60,
          lokasiPos: 'Pos A',
          waktu: '2026-09-01T08:00:00.000',
        ),
      );
      await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'curah_hujan',
          nilai: 35,
          lokasiPos: 'Pos B',
          waktu: '2026-09-01T10:00:00.000',
        ),
      );
      await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'pergeseran_tanah',
          nilai: 4,
          lokasiPos: 'Pos C',
          waktu: '2026-09-01T09:00:00.000',
        ),
      );

      final semua = await db.ambilSemuaPembacaan();
      expect(semua.length, 3);
      expect(semua.map((e) => e.lokasiPos).toList(), ['Pos B', 'Pos C', 'Pos A']);
    });

    test('Update hanya mengubah 1 baris sesuai where id', () async {
      final db = DatabaseHelper.instance;
      final id1 = await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'ketinggian_air',
          nilai: 75,
          lokasiPos: 'Pos Hulu',
          waktu: '2026-09-01T08:00:00.000',
        ),
      );
      final id2 = await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'curah_hujan',
          nilai: 15,
          lokasiPos: 'Pos Hilir',
          waktu: '2026-09-01T09:00:00.000',
        ),
      );

      final updatedRows = await db.ubahPembacaan(id1, 140);
      expect(updatedRows, 1);

      final semua = await db.ambilSemuaPembacaan();
      final row1 = semua.firstWhere((e) => e.id == id1);
      final row2 = semua.firstWhere((e) => e.id == id2);
      expect(row1.nilai, 140);
      expect(row2.nilai, 15);
    });

    test('Delete hanya menghapus 1 baris sesuai where id', () async {
      final db = DatabaseHelper.instance;
      final id1 = await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'ketinggian_air',
          nilai: 80,
          lokasiPos: 'Pos 1',
          waktu: '2026-09-01T08:00:00.000',
        ),
      );
      final id2 = await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'curah_hujan',
          nilai: 25,
          lokasiPos: 'Pos 2',
          waktu: '2026-09-01T09:00:00.000',
        ),
      );

      final deletedRows = await db.hapusPembacaan(id1);
      expect(deletedRows, 1);

      final semua = await db.ambilSemuaPembacaan();
      expect(semua.length, 1);
      expect(semua.first.id, id2);
      expect(semua.first.lokasiPos, 'Pos 2');
    });

    test('Data tetap persisten setelah database ditutup dan dibuka ulang', () async {
      final db = DatabaseHelper.instance;
      await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'pergeseran_tanah',
          nilai: 12.5,
          lokasiPos: 'Pos Tebing Utara',
          waktu: '2026-09-01T11:30:00.000',
        ),
      );

      await db.close();

      final setelahDibukaUlang = await DatabaseHelper.instance.ambilSemuaPembacaan();
      expect(setelahDibukaUlang.length, 1);
      expect(setelahDibukaUlang.first.jenisSensor, 'pergeseran_tanah');
      expect(setelahDibukaUlang.first.nilai, 12.5);
      expect(setelahDibukaUlang.first.lokasiPos, 'Pos Tebing Utara');
    });
  });

  group('Perhitungan Status Siaga dari Pembacaan Terbaru per Jenis Sensor', () {
    test('hitungStatusDariData & hitungStatusSiaga mengembalikan Aman, Waspada, Siaga', () {
      expect(SensorCubit.hitungStatusDariData(const []), 'Aman');

      expect(
        SensorCubit.hitungStatusDariData(const [
          PembacaanSensor(
            jenisSensor: 'ketinggian_air',
            nilai: 99,
            lokasiPos: 'Pos A',
            waktu: '2026-09-01T08:00:00.000',
          ),
          PembacaanSensor(
            jenisSensor: 'pergeseran_tanah',
            nilai: 4.9,
            lokasiPos: 'Pos B',
            waktu: '2026-09-01T08:00:00.000',
          ),
          PembacaanSensor(
            jenisSensor: 'curah_hujan',
            nilai: 19.9,
            lokasiPos: 'Pos C',
            waktu: '2026-09-01T08:00:00.000',
          ),
        ]),
        'Aman',
      );

      expect(
        DatabaseHelper.hitungStatusSiaga(const [
          PembacaanSensor(
            jenisSensor: 'ketinggian_air',
            nilai: 100,
            lokasiPos: 'Pos A',
            waktu: '2026-09-01T08:00:00.000',
          ),
        ]),
        'Waspada',
      );

      expect(
        DatabaseHelper.hitungStatusSiaga(const [
          PembacaanSensor(
            jenisSensor: 'pergeseran_tanah',
            nilai: 5,
            lokasiPos: 'Pos B',
            waktu: '2026-09-01T08:00:00.000',
          ),
        ]),
        'Waspada',
      );

      expect(
        DatabaseHelper.hitungStatusSiaga(const [
          PembacaanSensor(
            jenisSensor: 'curah_hujan',
            nilai: 50,
            lokasiPos: 'Pos C',
            waktu: '2026-09-01T08:00:00.000',
          ),
        ]),
        'Siaga',
      );
    });

    test('ambilStatusSiaga SQLite memakai pembacaan terbaru per jenis sensor', () async {
      final db = DatabaseHelper.instance;
      // Pembacaan lama berstatus Siaga
      await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'ketinggian_air',
          nilai: 180,
          lokasiPos: 'Pos Sungai A',
          waktu: '2026-09-01T07:00:00.000',
        ),
      );
      expect(await db.ambilStatusSiaga(), 'Siaga');

      // Pembacaan terbaru untuk jenis yang sama turun ke Aman
      await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'ketinggian_air',
          nilai: 60,
          lokasiPos: 'Pos Sungai A',
          waktu: '2026-09-01T08:00:00.000',
        ),
      );
      expect(await db.ambilStatusSiaga(), 'Aman');

      // Jenis sensor lain berstatus Waspada
      await db.tambahPembacaan(
        const PembacaanSensor(
          jenisSensor: 'curah_hujan',
          nilai: 30,
          lokasiPos: 'Pos Hujan B',
          waktu: '2026-09-01T08:30:00.000',
        ),
      );
      expect(await db.ambilStatusSiaga(), 'Waspada');
    });
  });

  group('Widget Test DashboardPage & RiwayatSensorPage', () {
    testWidgets('DashboardPage dapat menambah pembacaan ke SQLite dan membuka RiwayatSensorPage',
        (tester) async {
      await tester.pumpWidget(const AiotApp());
      await _pumpUntilFound(
        tester,
        find.text('Belum ada data sensor. Silakan tambahkan pembacaan terlebih dahulu.'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Peringatan Dini Bencana'), findsOneWidget);
      expect(find.text('Aman'), findsOneWidget);

      // Isi form pembacaan dengan nilai Siaga
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nilai (cm)'),
        '165',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Lokasi Pos Sensor'),
        'Pos Sungai Dayeuhkolot',
      );

      final tombolSimpan = find.widgetWithText(ElevatedButton, 'Simpan Pembacaan');
      await tester.ensureVisible(tombolSimpan);
      await tester.tap(tombolSimpan);
      await _pumpUntilFound(
        tester,
        find.text('Data pembacaan berhasil disimpan.'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data pembacaan berhasil disimpan.'), findsOneWidget);
      expect(find.text('Siaga'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Pos Sungai Dayeuhkolot'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pos Sungai Dayeuhkolot'), findsOneWidget);

      // Navigasi ke halaman Riwayat Sensor
      await tester.tap(find.widgetWithText(TextButton, 'Riwayat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _pumpUntilFound(
        tester,
        find.text('Lokasi: Pos Sungai Dayeuhkolot'),
      );
      await _pumpUntilFound(
        tester,
        find.byType(StatusBadge),
      );
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Sensor'), findsOneWidget);
      expect(find.text('Lokasi: Pos Sungai Dayeuhkolot'), findsOneWidget);
      expect(find.byType(StatusBadge), findsOneWidget);
      expect(find.text('Siaga'), findsOneWidget);
    });

    testWidgets(
        'RiwayatSensorPage membaca status AppBar langsung dari SQLite, mendukung Update & Delete via Dismissible',
        (tester) async {
      late int idLama;
      late int idBaru;

      await tester.runAsync(() async {
        final db = DatabaseHelper.instance;
        idLama = await db.tambahPembacaan(
          const PembacaanSensor(
            jenisSensor: 'curah_hujan',
            nilai: 25,
            lokasiPos: 'Pos Hujan Lama',
            waktu: '2026-09-01T08:00:00.000',
          ),
        );
        idBaru = await db.tambahPembacaan(
          const PembacaanSensor(
            jenisSensor: 'ketinggian_air',
            nilai: 160,
            lokasiPos: 'Pos Air Terbaru',
            waktu: '2026-09-01T10:00:00.000',
          ),
        );
      });

      // Render RiwayatSensorPage dengan SensorCubit yang BELUM memanggil muatData()
      // (state Cubit masih 'Aman'), untuk memastikan AppBar badge benar-benar dari SQLite.
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => SensorCubit(),
          child: const MaterialApp(home: RiwayatSensorPage()),
        ),
      );
      await _pumpUntilFound(tester, find.text('Lokasi: Pos Air Terbaru'));
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byType(AppBar),
          matching: find.widgetWithText(StatusBadge, 'Siaga'),
        ),
      );
      await tester.pumpAndSettle();

      // Status di AppBar harus 'Siaga' (dari SQLite), bukan 'Aman' (dari state Cubit sementara)
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.widgetWithText(StatusBadge, 'Siaga'),
        ),
        findsOneWidget,
      );

      // Verifikasi urutan terbaru di atas
      final posBaruY = tester.getTopLeft(find.text('Lokasi: Pos Air Terbaru')).dy;
      final posLamaY = tester.getTopLeft(find.text('Lokasi: Pos Hujan Lama')).dy;
      expect(posBaruY, lessThan(posLamaY));

      // UPDATE: ketuk item terbaru (160 -> invalid lalu valid 70 agar status turun ke Waspada)
      await tester.tap(find.text('Lokasi: Pos Air Terbaru'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Pembacaan Sensor'), findsOneWidget);

      // Validasi input tidak valid
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        'abc',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan nilai angka yang valid'), findsOneWidget);

      // Input angka valid (70 cm -> Aman untuk ketinggian_air, sehingga status keseluruhan jadi Waspada dari curah_hujan=25)
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        '70',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
      await _pumpUntilFound(
        tester,
        find.text('Data pembacaan berhasil diperbarui.'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data pembacaan berhasil diperbarui.'), findsOneWidget);
      expect(find.text('70.0 cm'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.widgetWithText(StatusBadge, 'Waspada'),
        ),
        findsOneWidget,
      );

      // Pastikan baris lain (idLama) tidak berubah di SQLite
      late List<PembacaanSensor> setelahUpdate;
      await tester.runAsync(() async {
        setelahUpdate = await DatabaseHelper.instance.ambilSemuaPembacaan();
      });
      expect(setelahUpdate.firstWhere((e) => e.id == idLama).nilai, 25);
      expect(setelahUpdate.firstWhere((e) => e.id == idBaru).nilai, 70);

      // Tunggu SnackBar update selesai sebelum menguji SnackBar delete
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // DELETE: geser (Dismissible) item Pos Hujan Lama ke kiri -> konfirmasi Hapus
      final targetDismissible = find.byKey(ValueKey<int?>(idLama));
      await tester.drag(targetDismissible, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Pembacaan?'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
      await _pumpUntilFound(
        tester,
        find.text('Data pembacaan berhasil dihapus.'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data pembacaan berhasil dihapus.'), findsOneWidget);
      expect(find.text('Lokasi: Pos Hujan Lama'), findsNothing);
      expect(find.text('Lokasi: Pos Air Terbaru'), findsOneWidget);

      // Setelah curah_hujan=25 dihapus dan hanya ketinggian_air=70 tersisa, AppBar harus jadi 'Aman'
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.widgetWithText(StatusBadge, 'Aman'),
        ),
        findsOneWidget,
      );
    });
  });
}
