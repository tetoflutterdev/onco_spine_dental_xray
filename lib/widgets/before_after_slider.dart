import 'dart:typed_data';
import 'package:flutter/material.dart';

class BeforeAfterSlider extends StatefulWidget {
  final Uint8List beforeBytes;
  final Uint8List afterBytes;
  final double height;

  const BeforeAfterSlider({
    super.key,
    required this.beforeBytes,
    required this.afterBytes,
    this.height = 300,
  });

  @override
  State<BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<BeforeAfterSlider> {
  double _splitRatio = 0.5;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: widget.height,
        width: double.infinity,
        color: Colors.black,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth;
            final dividerX = (maxWidth * _splitRatio).clamp(0.0, maxWidth);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _splitRatio =
                      (details.localPosition.dx / maxWidth).clamp(0.02, 0.98);
                });
              },
              onTapDown: (details) {
                setState(() {
                  _splitRatio =
                      (details.localPosition.dx / maxWidth).clamp(0.02, 0.98);
                });
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // الصورة المحسّنة بـ CLAHE (الخلفية الكاملة)
                  Image.memory(
                    widget.afterBytes,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),

                  // الصورة الأصلية مقصوصة حسب موضع السلايدر
                  ClipRect(
                    clipper: _LeftSplitClipper(dividerX),
                    child: Image.memory(
                      widget.beforeBytes,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  ),

                  // الخط الفاصل والمقبض
                  Positioned(
                    left: dividerX - 18,
                    top: 0,
                    bottom: 0,
                    width: 36,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 2.5,
                          color: const Color(0xFF00D4FF),
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A0E14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF00D4FF),
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.compare_arrows,
                            size: 18,
                            color: Color(0xFF00D4FF),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // شارات التوضيح العلوية
                  Positioned(
                    top: 10,
                    left: 10,
                    child: _buildBadge('الأصلية (Raw)', Colors.black87),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _buildBadge(
                      'محسّنة (CLAHE 8×8)',
                      const Color(0xFF00D4FF).withOpacity(0.22),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LeftSplitClipper extends CustomClipper<Rect> {
  final double splitX;

  const _LeftSplitClipper(this.splitX);

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, splitX, size.height);

  @override
  bool shouldReclip(_LeftSplitClipper oldClipper) => oldClipper.splitX != splitX;
}
