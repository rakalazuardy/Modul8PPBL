
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../cubit/sensor_cubit.dart';
import '../db/database_helper.dart';
import '../models/pembacaan_sensor.dart';
import '../widgets/status_badge.dart';

class RiwayatSensorPage extends StatefulWidget {
  const RiwayatSensorPage({super.key});

  @override
  State<RiwayatSensorPage> createState() => _RiwayatSensorPageState();
}

class _RiwayatSensorPageState extends State<RiwayatSensorPage> {
  late Future<List<PembacaanSensor>> _futureRiwayat;
  late Future<String> _futureStatusSiaga;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  void _muatData() {
    _futureRiwayat = DatabaseHelper.instance.ambilSemuaPembacaan();
    _futureStatusSiaga = DatabaseHelper.instance.ambilStatusSiaga();
  }

  SensorCubit? _tryReadSensorCubit() {
    try {
      return context.read<SensorCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _refresh() async {
    setState(_muatData);
    await Future.wait([_futureRiwayat, _futureStatusSiaga]);
    if (!mounted) return;
    await _tryReadSensorCubit()?.muatData();
  }

  Future<void> _ubahNilai(PembacaanSensor data) async {
    if (data.id == null) return;

    final hasil = await showDialog<double>(
      context: context,
      builder: (_) => _DialogUbahNilai(data: data),
    );

    if (hasil != null) {
      await DatabaseHelper.instance.ubahPembacaan(data.id!, hasil);
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data pembacaan berhasil diperbarui.'),
        ),
      );
    }
  }

  Future<void> _hapusData(PembacaanSensor data) async {
    if (data.id == null) return;

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Pembacaan?'),
        content: Text(
          'Hapus data ${data.namaSensor} dari ${data.lokasiPos}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      await DatabaseHelper.instance.hapusPembacaan(data.id!);
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data pembacaan berhasil dihapus.'),
        ),
      );
    }
  }

  String _formatWaktu(String waktu) {
    final tanggal = DateTime.tryParse(waktu);
    if (tanggal == null) return waktu;

    return DateFormat('dd MMM yyyy, HH:mm').format(tanggal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Sensor'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: FutureBuilder<String>(
                future: _futureStatusSiaga,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    );
                  }
                  return StatusBadge(status: snapshot.data ?? 'Aman');
                },
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<PembacaanSensor>>(
        future: _futureRiwayat,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          final data = snapshot.data ?? [];

          if (data.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: const [
                  SizedBox(height: 180),
                  Icon(
                    Icons.sensors_off,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Center(
                    child: Text('Belum ada riwayat pembacaan sensor.'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: data.length,
              itemBuilder: (context, index) {
                final item = data[index];

                return Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.only(right: 20),
                    alignment: Alignment.centerRight,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: Colors.white,
                    ),
                  ),
                  confirmDismiss: (_) async {
                    await _hapusData(item);
                    return false;
                  },
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue.withValues(alpha: 0.1),
                        child: Icon(
                          item.jenisSensor == 'ketinggian_air'
                              ? Icons.water
                              : item.jenisSensor == 'pergeseran_tanah'
                                  ? Icons.terrain
                                  : Icons.cloud,
                          color: Colors.blue,
                        ),
                      ),
                      title: Text(
                        item.namaSensor,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Lokasi: ${item.lokasiPos}'),
                            Text(_formatWaktu(item.waktu)),
                            const SizedBox(height: 4),
                            Text(
                              'ID: ${item.id}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${item.nilai} ${item.satuan}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ketuk untuk edit',
                            style: TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                      onTap: () => _ubahNilai(item),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _DialogUbahNilai extends StatefulWidget {
  final PembacaanSensor data;

  const _DialogUbahNilai({required this.data});

  @override
  State<_DialogUbahNilai> createState() => _DialogUbahNilaiState();
}

class _DialogUbahNilaiState extends State<_DialogUbahNilai> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.data.nilai.toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;

    final nilai = double.parse(
      _controller.text.trim().replaceAll(',', '.'),
    );
    Navigator.pop(context, nilai);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Pembacaan Sensor'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          decoration: InputDecoration(
            labelText: 'Nilai baru (${widget.data.satuan})',
            border: const OutlineInputBorder(),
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
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
