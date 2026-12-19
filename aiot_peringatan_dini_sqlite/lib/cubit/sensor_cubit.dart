
import 'package:flutter_bloc/flutter_bloc.dart';

import '../db/database_helper.dart';
import '../models/pembacaan_sensor.dart';

class SensorState {
  final List<PembacaanSensor> pembacaan;
  final String status;
  final bool isLoading;
  final String? error;

  const SensorState({
    this.pembacaan = const [],
    this.status = 'Aman',
    this.isLoading = false,
    this.error,
  });

  SensorState copyWith({
    List<PembacaanSensor>? pembacaan,
    String? status,
    bool? isLoading,
    String? error,
  }) {
    return SensorState(
      pembacaan: pembacaan ?? this.pembacaan,
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class SensorCubit extends Cubit<SensorState> {
  final DatabaseHelper _database = DatabaseHelper.instance;

  SensorCubit() : super(const SensorState());

  Future<void> muatData() async {
    emit(state.copyWith(isLoading: true, error: null));

    try {
      final semuaData = await _database.ambilSemuaPembacaan();
      final dataTerbaru =
          await _database.ambilPembacaanTerbaruPerJenis();

      final status = hitungStatus(dataTerbaru);

      emit(SensorState(
        pembacaan: semuaData,
        status: status,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: 'Gagal memuat data: $e',
      ));
    }
  }

  Future<void> tambahData(PembacaanSensor data) async {
    await _database.tambahPembacaan(data);
    await muatData();
  }

  Future<void> ubahData(int id, double nilaiBaru) async {
    await _database.ubahPembacaan(id, nilaiBaru);
    await muatData();
  }

  Future<void> hapusData(int id) async {
    await _database.hapusPembacaan(id);
    await muatData();
  }

  static String hitungStatusDariData(List<PembacaanSensor> dataTerbaru) {
    return DatabaseHelper.hitungStatusSiaga(dataTerbaru);
  }

  String hitungStatus(List<PembacaanSensor> dataTerbaru) {
    return hitungStatusDariData(dataTerbaru);
  }
}
