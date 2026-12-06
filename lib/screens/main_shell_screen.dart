import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/xray_case.dart';
import '../services/case_storage_service.dart';
import '../services/modality_classifier_service.dart';
import '../services/tflite_service.dart';
import 'tabs/archive_tab.dart';
import 'tabs/diagnosis_report_tab.dart';
import 'tabs/patient_registration_tab.dart';
import 'tabs/upload_enhance_tab.dart';

class MainShellScreen extends StatefulWidget {
  final TfliteService tfliteService;
  final CaseStorageService storageService;

  const MainShellScreen({
    super.key,
    required this.tfliteService,
    required this.storageService,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  Uint8List? _rawBytes;
  Uint8List? _enhancedBytes;
  ModalityClassificationResult? _classification;
  XrayCase? _activeCase;

  @override
  void initState() {
    super.initState();
    _activeCase = widget.storageService.latestCase;
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'الرفع وتحسين CLAHE',
      'بيانات المريض والتوجيه',
      'التشخيص والتقرير المفصل',
      'أرشيف الحالات التخصصية',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          UploadEnhanceTab(
            rawBytes: _rawBytes,
            enhancedBytes: _enhancedBytes,
            classification: _classification,
            onImageProcessed: ({
              required Uint8List rawBytes,
              required Uint8List enhancedBytes,
              required ModalityClassificationResult classification,
            }) {
              setState(() {
                _rawBytes = rawBytes;
                _enhancedBytes = enhancedBytes;
                _classification = classification;
              });
            },
            onProceedNext: () => setState(() => _currentIndex = 1),
          ),
          PatientRegistrationTab(
            rawBytes: _rawBytes,
            enhancedBytes: _enhancedBytes,
            classification: _classification,
            tfliteService: widget.tfliteService,
            storageService: widget.storageService,
            onDiagnosisCompleted: (analyzedCase) {
              setState(() {
                _activeCase = analyzedCase;
                _currentIndex = 2;
              });
            },
          ),
          DiagnosisReportTab(
            activeCase: _activeCase,
            tfliteService: widget.tfliteService,
            storageService: widget.storageService,
            onCaseUpdated: (updated) {
              setState(() => _activeCase = updated);
            },
          ),
          ArchiveTab(
            storageService: widget.storageService,
            onOpenCase: (selected) {
              setState(() {
                _activeCase = selected;
                _currentIndex = 2;
              });
            },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_fix_high_outlined),
            selectedIcon: Icon(Icons.auto_fix_high),
            label: 'الرفع والتحسين',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_add_outlined),
            selectedIcon: Icon(Icons.person_add),
            label: 'بيانات المريض',
          ),
          NavigationDestination(
            icon: Icon(Icons.biotech_outlined),
            selectedIcon: Icon(Icons.biotech),
            label: 'التشخيص',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'الأرشيف',
          ),
        ],
      ),
    );
  }
}
