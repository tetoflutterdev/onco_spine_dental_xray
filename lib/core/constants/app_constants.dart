import '../../models/xray_case.dart';

class SpecialtyDetectorConfig {
  final XrayCategory category;
  final String displayName;
  final String modelPath;
  final int inputSize;
  final double confidenceThreshold;
  final double iouThreshold;
  final List<String> labels;
  final Map<String, String> arabicDescriptions;

  const SpecialtyDetectorConfig({
    required this.category,
    required this.displayName,
    required this.modelPath,
    this.inputSize = 640,
    required this.confidenceThreshold,
    this.iouThreshold = 0.45,
    required this.labels,
    required this.arabicDescriptions,
  });
}

class AppConstants {
  AppConstants._();

  static const String appName = 'OSD X-Ray Studio';

  // موديل التوجيه الثلاثي (أورام / عمود فقري / أسنان)
  static const String routerModelPath =
      'assets/models/osd_modality_router.tflite';
  static const int routerInputSize = 224;

  static const double normDivisor = 255.0;

  // إعدادات CLAHE للعرض البصري
  static const int claheTileGridSize = 8;
  static const double claheClipLimit = 2.0;

  // سجل الموديلات الثلاثة المتخصصة في الإصدار الرابع
  static const Map<XrayCategory, SpecialtyDetectorConfig> detectorConfigs = {
    
    // tumor_btxrd_yolo11 إعدادات الموديل المتخصص في الأشعة السينية للأورام
    XrayCategory.tumor: SpecialtyDetectorConfig(
      category: XrayCategory.tumor,
      displayName: 'BTXRD-Oncology-YOLO11',
      modelPath: 'assets/models/tumor_btxrd_yolo11.tflite',
      confidenceThreshold: 0.25,
      labels: ['benign_tumor', 'malignant_tumor', 'bone_lesion'],
      arabicDescriptions: {
        'benign_tumor': 'كتلة / ورم عظمي حميد محتمل (Benign Tumor)',
        'malignant_tumor': 'آفة ورمية عالية الخطورة (Malignant Tumor)',
        'bone_lesion': 'تآكل أو آفة نسيجية بالعظم (Bone Lesion)',
      },
    ),

    // spine_yolo11_detector إعدادات الموديل المتخصص في الأشعة السينية للعمود الفقري
    XrayCategory.spine: SpecialtyDetectorConfig(
      category: XrayCategory.spine,
      displayName: 'SpineXR-YOLO11',
      modelPath: 'assets/models/spine_yolo11_detector.tflite',
      confidenceThreshold: 0.25,
      labels: [
        'disc_narrowing',
        'osteophyte',
        'spondylolisthesis',
        'vertebral_fracture',
      ],
      arabicDescriptions: {
        'disc_narrowing': 'ضيق في المسافة الغضروفية بين الفقرات',
        'osteophyte': 'نتوءات عظمية / خشونة فقرات (Osteophyte)',
        'spondylolisthesis': 'انزلاق فقاري (Spondylolisthesis)',
        'vertebral_fracture': 'كسر انضغاطي بالفقرة (Vertebral Fracture)',
      },
    ),
    
    // dental_yolo11_detector إعدادات الموديل المتخصص في الأشعة السينية للأسنان
    XrayCategory.dental: SpecialtyDetectorConfig(
      category: XrayCategory.dental,
      displayName: 'DentalPanoramic-YOLO11',
      modelPath: 'assets/models/dental_yolo11_detector.tflite',
      confidenceThreshold: 0.25,
      labels: [
        'caries',
        'impacted_tooth',
        'periapical_lesion',
        'root_canal_issue',
      ],
      arabicDescriptions: {
        'caries': 'تسوس عميق بالسن (Dental Caries)',
        'impacted_tooth': 'ضرس / سن مطمور (Impacted Tooth)',
        'periapical_lesion': 'خراج / التهاب ذروي حول الجذر',
        'root_canal_issue': 'مشكلة في حشو العصب / الجذور',
      },
    ),
  };
}
