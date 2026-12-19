
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'cubit/sensor_cubit.dart';
import 'pages/dashboard_page.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi SQLite FFI hanya untuk platform desktop (Windows, Linux, macOS)
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const AiotApp());
}

class AiotApp extends StatelessWidget {
  const AiotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SensorCubit()..muatData(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'AIoT Peringatan Dini',
        theme: AppTheme.lightTheme,
        home: const DashboardPage(),
      ),
    );
  }
}
