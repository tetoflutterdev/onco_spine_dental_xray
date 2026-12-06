import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/xray_case.dart';
import '../../services/case_storage_service.dart';
import '../../services/tflite_service.dart';

class DiagnosisReportTab extends StatefulWidget {
  final XrayCase? activeCase;
  final TfliteService tfliteService;
  final CaseStorageService storageService;
  final void Function(XrayCase updatedCase) onCaseUpdated;

  const DiagnosisReportTab({
    super.key,
    required this.activeCase,
    required this.tfliteService,
    required this.storageService,
    required this.onCaseUpdated,
  });

  @override
  State<DiagnosisReportTab> createState() => _DiagnosisReportTabState();
}

class _DiagnosisReportTabState extends State<DiagnosisReportTab> {
  bool _showBoundingBoxes = true;
  bool _isReanalyzing = false;

  Future<void> _rerunSpecialistModel() async {
    final current = widget.activeCase;
    if (current == null) return;

    setState(() => _isReanalyzing = true);
    try {
      final output = await widget.tfliteService.diagnoseCase(current);
      final updated = await widget.storageService.updateCaseDiagnosis(
        caseId: current.id,
        annotatedBytes: output.annotatedImageBytes,
        findings: output.findings,
        detailedReport: output.detailedReport,
        modelUsed: output.modelUsed,
        inferenceMs: output.inferenceMs,
      );
      widget.onCaseUpdated(updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذرت إعادة التحليل: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isReanalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final xrayCase = widget.activeCase;

    if (xrayCase == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.analytics_outlined, size: 56, color: Colors.white38),
              SizedBox(height: 12),
              Text(
                'لم يتم اختيار حالة لعرض التقرير',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'قم بتسجيل حالة جديدة أو اختر حالة محفوظة من الأرشيف.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            ],
          ),
        ),
      );
    }

    final displayPath = (_showBoundingBoxes &&
            xrayCase.annotatedImagePath != null &&
            File(xrayCase.annotatedImagePath!).existsSync())
        ? xrayCase.annotatedImagePath!
        : xrayCase.enhancedImagePath;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // بطاقة تعريف الحالة والمريض
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: xrayCase.category.badgeColor.withOpacity(0.18),
                child: Icon(
                  xrayCase.category.icon,
                  color: xrayCase.category.badgeColor,
                ),
              ),
              title: Text(
                xrayCase.patientName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'العمر: ${xrayCase.patientAge} سنة • ${xrayCase.category.shortLabel}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: xrayCase.category.badgeColor.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${xrayCase.inferenceMs} ms',
                  style: TextStyle(
                    color: xrayCase.category.badgeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // عارض الصورة المعلّمة بمربعات الكشف
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 300,
              color: Colors.black,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(displayPath),
                    fit: BoxFit.contain,
                  ),
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      onPressed: () {
                        setState(
                            () => _showBoundingBoxes = !_showBoundingBoxes);
                      },
                      icon: Icon(
                        _showBoundingBoxes
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 16,
                      ),
                      label: Text(
                        _showBoundingBoxes
                            ? 'إخفاء مربعات الكشف'
                            : 'إظهار مربعات الكشف',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // قائمة المؤشرات المكتشفة
          const Text(
            'المؤشرات والآفات المكتشفة',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          ...xrayCase.findings.map((finding) {
            final pct = (finding.confidence * 100).toStringAsFixed(1);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  Icons.track_changes,
                  color: xrayCase.category.badgeColor,
                ),
                title: Text(
                  finding.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text(
                  finding.notes,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0E14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF263244)),
                  ),
                  child: Text(
                    '$pct%',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00D4FF),
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 12),

          // التقرير الإشعاعي المفصل
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'التقرير الإشعاعي المفصل',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(
                      ClipboardData(text: xrayCase.detailedReport));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ التقرير الطبي.')),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('نسخ التقرير'),
              ),
            ],
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(
                xrayCase.detailedReport,
                style: const TextStyle(height: 1.6, fontSize: 13.5),
              ),
            ),
          ),
          const SizedBox(height: 14),

          ElevatedButton.icon(
            onPressed: _isReanalyzing ? null : _rerunSpecialistModel,
            icon: _isReanalyzing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                : const Icon(Icons.refresh),
            label: Text(
              _isReanalyzing
                  ? 'جاري إعادة تشغيل النموذج...'
                  : 'إعادة تشغيل النموذج المتخصص',
            ),
          ),
        ],
      ),
    );
  }
}
