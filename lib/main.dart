import 'package:flutter/material.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_shell_screen.dart';
import 'services/case_storage_service.dart';
import 'services/tflite_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tfliteService = TfliteService();
  final storageService = CaseStorageService();

  await Future.wait([
    tfliteService.initialize(),
    storageService.initialize(),
  ]);

  runApp(
    OsdXrayStudioApp(
      tfliteService: tfliteService,
      storageService: storageService,
    ),
  );
}

class OsdXrayStudioApp extends StatefulWidget {
  final TfliteService tfliteService;
  final CaseStorageService storageService;

  const OsdXrayStudioApp({
    super.key,
    required this.tfliteService,
    required this.storageService,
  });

  @override
  State<OsdXrayStudioApp> createState() => _OsdXrayStudioAppState();
}

class _OsdXrayStudioAppState extends State<OsdXrayStudioApp> {
  @override
  void dispose() {
    widget.tfliteService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: MainShellScreen(
        tfliteService: widget.tfliteService,
        storageService: widget.storageService,
      ),
    );
  }
}
