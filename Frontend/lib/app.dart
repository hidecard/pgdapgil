import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'services/api_service.dart';

part 'models/models.dart';
part 'screens/admin_entry_screen.dart';
part 'screens/admin_screens.dart';
part 'screens/login_screen.dart';
part 'screens/student_reports_screen.dart';
part 'screens/student_screens.dart';
part 'state/prototype_app.dart';
part 'widgets/dashboard_widgets.dart';
part 'widgets/shared_widgets.dart';

const _ink = Color(0xFF171629);
const _lime = Color(0xFFC6EC62);
const _canvas = Color(0xFFF4F5F2);
const _muted = Color(0xFF777985);

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.apiService});

  /// Injectable API layer. Production passes nothing (real ApiService);
  /// widget tests pass a fake so login and loading never touch the network.
  final ApiService? apiService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PGDA Phil',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _canvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _lime,
          primary: _ink,
          surface: Colors.white,
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(
            color: _ink,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
          titleLarge: TextStyle(color: _ink, fontWeight: FontWeight.w700),
          titleMedium: TextStyle(color: _ink, fontWeight: FontWeight.w600),
          bodyMedium: TextStyle(color: _ink),
          bodySmall: TextStyle(color: _muted),
        ),
      ),
      home: PrototypeApp(apiService: apiService),
    );
  }
}
