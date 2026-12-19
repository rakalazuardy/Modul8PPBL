
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/sensor_cubit.dart';
import '../models/pembacaan_sensor.dart';
import 'riwayat_sensor_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _formKey = GlobalKey<FormState>();
  final _nilaiController = TextEditingController();
  final _lokasiController = TextEditingController();

  String _jenisSensor = 'ketinggian_air';

  @override
  void dispose() {
    _nilaiController.dispose();
    _lokasiController.dispose();
    super.dispose();
  }

  String _namaSensor(String jenis) {
    switch (jenis) {
      case 'ketinggian_air':
        return 'Ketinggian Air';
      case 'pergeseran_tanah':
        return 'Pergeseran Tanah';
      case 'curah_hujan':
        return 'Curah Hujan';
      default:
        return jenis;
    }
  }

  String _satuan(String jenis) {
    switch (jenis) {
      case 'ketinggian_air':
        return 'cm';
      case 'pergeseran_tanah':
        return 'mm';
      case 'curah_hujan':
        return 'mm/jam';
      default:
        return '';
    }
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'Siaga':
        return Colors.red;
      case 'Waspada':
        return Colors.orange.shade800;
      default:
        return Colors.green.shade700;
    }
  }

  Future<void> _simpanPembacaan() async {
    if (!_formKey.currentState!.validate()) return;

    final nilai = double.parse(
      _nilaiController.text.trim().replaceAll(',', '.'),
    );

    final data = PembacaanSensor(
      jenisSensor: _jenisSensor,
      nilai: nilai,
      lokasiPos: _lokasiController.text.trim(),
      waktu: DateTime.now().toIso8601String(),
    );

    await context.read<SensorCubit>().tambahData(data);

    _nilaiController.clear();
    _lokasiController.clear();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data pembacaan berhasil disimpan.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Peringatan Dini Bencana',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const RiwayatSensorPage(),
                ),
              );
            },
            child: const Text('Riwayat'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<SensorCubit, SensorState>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () => context.read<SensorCubit>().muatData(),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'STATUS WILAYAH',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1,
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.status,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: _warnaStatus(state.status),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Status berdasarkan pembacaan sensor terbaru.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  'Tambah Pembacaan',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),

                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jenis Sensor',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),

                      DropdownButtonFormField<String>(
                        initialValue: _jenisSensor,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'ketinggian_air',
                            child: Text('Ketinggian Air'),
                          ),
                          DropdownMenuItem(
                            value: 'pergeseran_tanah',
                            child: Text('Pergeseran Tanah'),
                          ),
                          DropdownMenuItem(
                            value: 'curah_hujan',
                            child: Text('Curah Hujan'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _jenisSensor = value);
                          }
                        },
                      ),

                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _nilaiController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Nilai (${_satuan(_jenisSensor)})',
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        validator: (value) {
                          final parsed = double.tryParse(
                            (value ?? '').trim().replaceAll(',', '.'),
                          );

                          if (parsed == null || !parsed.isFinite || parsed < 0) {
                            return 'Masukkan nilai angka yang valid';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _lokasiController,
                        decoration: const InputDecoration(
                          labelText: 'Lokasi Pos Sensor',
                          hintText: 'Contoh: Pos Sungai A',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Lokasi sensor wajib diisi';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: state.isLoading
                              ? null
                              : _simpanPembacaan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2457A7),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Simpan Pembacaan'),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ringkasan Sensor',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RiwayatSensorPage(),
                          ),
                        );
                      },
                      child: const Text('Lihat Semua'),
                    ),
                  ],
                ),

                if (state.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (state.pembacaan.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Belum ada data sensor. Silakan tambahkan pembacaan terlebih dahulu.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  ..._buatRingkasan(state.pembacaan),

                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      state.error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buatRingkasan(List<PembacaanSensor> semuaData) {
    final Map<String, PembacaanSensor> terbaru = {};

    for (final data in semuaData) {
      terbaru.putIfAbsent(data.jenisSensor, () => data);
    }

    return terbaru.values.map((data) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _namaSensor(data.jenisSensor),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    data.lokasiPos,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${data.nilai} ${data.satuan}',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}
