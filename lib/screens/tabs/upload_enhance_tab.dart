import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:osid_x_ray/models/xray_case.dart';
import '../../services/modality_classifier_service.dart';
import '../../utils/image_preprocessor.dart';
import '../../widgets/before_after_slider.dart';

class UploadEnhanceTab extends StatefulWidget {
  final Uint8List? rawBytes;
  final Uint8List? enhancedBytes;
  final ModalityClassificationResult? classification;
  final void Function({
    required Uint8List rawBytes,
    required Uint8List enhancedBytes,
    required ModalityClassificationResult classification,
  }) onImageProcessed;
  final VoidCallback onProceedNext;

  const UploadEnhanceTab({
    super.key,
    required this.rawBytes,
    required this.enhancedBytes,
    required this.classification,
    required this.onImageProcessed,
    required this.onProceedNext,
  });

  @override
  State<UploadEnhanceTab> createState() => _UploadEnhanceTabState();
}

class _UploadEnhanceTabState extends State<UploadEnhanceTab> {
  final ImagePicker _picker = ImagePicker();
  final ModalityClassifierService _classifier = ModalityClassifierService();
  bool _isProcessing = false;
  bool _isSavingGallery = false;

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  Future<void> _pickAndProcess(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 100,
      );
      if (picked == null) return;

      setState(() => _isProcessing = true);

      final rawBytes = await picked.readAsBytes();

      // تشغيل تحسين CLAHE والتصنيف الأولي بالتوازي دون تجميد الواجهة
      final results = await Future.wait([
        compute(ImagePreprocessor.applyClahe, rawBytes),
        _classifier.classifyXrayModality(rawBytes),
      ]);

      final enhancedBytes = results[0] as Uint8List;
      final classification = results[1] as ModalityClassificationResult;

      widget.onImageProcessed(
        rawBytes: rawBytes,
        enhancedBytes: enhancedBytes,
        classification: classification,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر معالجة الصورة: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _saveEnhancedToGallery() async {
    if (widget.enhancedBytes == null) return;
    setState(() => _isSavingGallery = true);
    try {
      await Gal.putImageBytes(
        widget.enhancedBytes!,
        album: 'OSD X-Ray Studio',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ نسخة CLAHE المحسّنة في الاستوديو بنجاح.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر الحفظ في الاستوديو: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingGallery = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = widget.rawBytes != null && widget.enhancedBytes != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // بطاقة التعريف بالتخصصات الثلاثة
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_fix_high, color: Color(0xFF00D4FF)),
                      const SizedBox(width: 10),
                      Text(
                        'تحسين التباين الإشعاعي (CLAHE 8×8)',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'مخصص لأشعة الأورام العظمية، العمود الفقري، والأسنان البانورامية. يتم الحفاظ على الصورة الخام دون تعديل لتمريرها بدقة إلى نماذج YOLO11.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // أزرار الرفع والتصوير
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () => _pickAndProcess(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('اختيار من الاستوديو'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () => _pickAndProcess(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('التقاط بالكاميرا'),
                ),
              ),
            ],
          ),

          if (_isProcessing) ...[
            const SizedBox(height: 36),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'جاري تطبيق معادلات CLAHE وتحديد التخصص الأولي...',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ] else if (hasImage) ...[
            const SizedBox(height: 18),
            BeforeAfterSlider(
              beforeBytes: widget.rawBytes!,
              afterBytes: widget.enhancedBytes!,
              height: 310,
            ),
            const SizedBox(height: 14),
            if (widget.classification != null)
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0x2200D4FF),
                    child: Icon(Icons.radar, color: Color(0xFF00D4FF)),
                  ),
                  title: Text(
                    'التوجيه المقترح: ${widget.classification!.suggestedCategory.arabicTitle}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '${widget.classification!.engineNote} (${(widget.classification!.confidence * 100).toStringAsFixed(0)}%)',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSavingGallery ? null : _saveEnhancedToGallery,
                    icon: const Icon(Icons.download_outlined),
                    label: Text(
                      _isSavingGallery ? 'جاري الحفظ...' : 'حفظ المحسّنة',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: widget.onProceedNext,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('التالي: بيانات المريض والتشخيص'),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 32),
            Container(
              height: 210,
              decoration: BoxDecoration(
                color: const Color(0xFF121822),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF263244)),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.biotech_outlined,
                    size: 54,
                    color: Color(0xFF00D4FF),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'ارفع صورة أشعة (أورام • عمود فقري • أسنان)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'للمقارنة الفورية بين الصورة الخام و CLAHE وتوجيهها للنموذج المتخصص',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
