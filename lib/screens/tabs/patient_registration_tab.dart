import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../models/xray_case.dart';
import '../../services/case_storage_service.dart';
import '../../services/modality_classifier_service.dart';
import '../../services/tflite_service.dart';

class PatientRegistrationTab extends StatefulWidget {
  final Uint8List? rawBytes;
  final Uint8List? enhancedBytes;
  final ModalityClassificationResult? classification;
  final TfliteService tfliteService;
  final CaseStorageService storageService;
  final void Function(XrayCase analyzedCase) onDiagnosisCompleted;

  const PatientRegistrationTab({
    super.key,
    required this.rawBytes,
    required this.enhancedBytes,
    required this.classification,
    required this.tfliteService,
    required this.storageService,
    required this.onDiagnosisCompleted,
  });

  @override
  State<PatientRegistrationTab> createState() => _PatientRegistrationTabState();
}

class _PatientRegistrationTabState extends State<PatientRegistrationTab> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();

  late XrayCategory _selectedCategory;
  bool _isRunningDiagnosis = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory =
        widget.classification?.suggestedCategory ?? XrayCategory.tumor;
  }

  @override
  void didUpdateWidget(covariant PatientRegistrationTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.classification != null &&
        widget.classification != oldWidget.classification) {
      _selectedCategory = widget.classification!.suggestedCategory;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _saveAndRunSpecialistModel() async {
    if (widget.rawBytes == null || widget.enhancedBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى رفع صورة أشعة أولاً من تبويب الرفع والتحسين.'),
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isRunningDiagnosis = true);

    try {
      // 1. حفظ الحالة والصورتين محلياً
      final savedCase = await widget.storageService.createAndSaveCase(
        patientName: _nameController.text,
        patientAge: int.parse(_ageController.text.trim()),
        category: _selectedCategory,
        classificationConfidence: widget.classification?.confidence ?? 0.90,
        originalBytes: widget.rawBytes!,
        enhancedBytes: widget.enhancedBytes!,
      );

      // 2. تشغيل الموديل المتخصص (BTXRD / Spine / Dental)
      final diagnosis = await widget.tfliteService.diagnoseCase(savedCase);

      // 3. تحديث الحالة بنتائج الموديل والتقرير الطبي
      final completedCase = await widget.storageService.updateCaseDiagnosis(
        caseId: savedCase.id,
        annotatedBytes: diagnosis.annotatedImageBytes,
        findings: diagnosis.findings,
        detailedReport: diagnosis.detailedReport,
        modelUsed: diagnosis.modelUsed,
        inferenceMs: diagnosis.inferenceMs,
      );

      if (mounted) {
        widget.onDiagnosisCompleted(completedCase);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تشغيل الموديل: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isRunningDiagnosis = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = widget.rawBytes != null && widget.enhancedBytes != null;

    if (!hasImage) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.image_not_supported_outlined,
                  size: 56, color: Colors.white38),
              SizedBox(height: 12),
              Text(
                'لا توجد صورة أشعة محمّلة حالياً',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'انتقل إلى التبويب الأول (الرفع والتحسين) لاختيار صورة أشعة وتجهيزها.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // معاينة مصغرة للصورة المحسّنة
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 160,
                color: Colors.black,
                child: Image.memory(
                  widget.enhancedBytes!,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // بيانات المريض
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '1. بيانات المريض الأساسية',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'اسم المريض بالكامل',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'يرجى إدخال اسم المريض'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _ageController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'العمر (بالسنوات)',
                        prefixIcon: const Icon(Icons.cake_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (val) {
                        final age = int.tryParse(val?.trim() ?? '');
                        if (age == null || age <= 0 || age > 125) {
                          return 'يرجى إدخال عمر صحيح';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // اختيار التخصص الدقيق (توجيه الموديل)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '2. توجيه الحالة للنموذج المتخصص',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<XrayCategory>(
                      value: _selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'القسم الطبي ونموذج الكشف',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: XrayCategory.values.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Row(
                            children: [
                              Icon(cat.icon, color: cat.badgeColor, size: 20),
                              const SizedBox(width: 10),
                              Text(cat.arabicTitle),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0E14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF263244)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _selectedCategory.icon,
                            color: _selectedCategory.badgeColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'النموذج المعيّن: ${_selectedCategory.specialistModelName}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            ElevatedButton.icon(
              onPressed:
                  _isRunningDiagnosis ? null : _saveAndRunSpecialistModel,
              icon: _isRunningDiagnosis
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(Icons.biotech),
              label: Text(
                _isRunningDiagnosis
                    ? 'جاري الفحص بالنموذج المتخصص...'
                    : 'حفظ الحالة وتشغيل الفحص الآلي',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
