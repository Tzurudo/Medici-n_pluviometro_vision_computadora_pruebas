import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A library of high-visibility, senior-friendly UI components for a Pluviometer app.
/// This includes leveling indicators, alignment molds, and glowing action buttons.

// ========================================
// LEVELING INDICATOR (SNIPER STYLE)
// ========================================

class LevelingIndicator extends StatelessWidget {
  final double tiltX;
  final double tiltY;
  final bool isLevel;

  const LevelingIndicator({
    super.key,
    required this.tiltX,
    required this.tiltY,
    required this.isLevel,
  });

  @override
  Widget build(BuildContext context) {
    const double containerSize = 120.0;
    const double ballSize = 30.0;

    // Movement sensitivity adjustment
    double posX = (tiltX * 4.0).clamp(-45.0, 45.0);
    double posY = (tiltY * 4.0).clamp(-45.0, 45.0);

    // State-based colors for maximum clarity
    final Color ballColor = isLevel ? Colors.blue : Colors.yellow;
    final Color ballBorderColor = isLevel ? Colors.white : Colors.black;
    const Color crossColor = Colors.white;

    return Center(
      child: SizedBox(
        width: containerSize + 80,
        height: containerSize + 80,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Quadrant Background (Circle divided in 4)
            Container(
              width: containerSize,
              height: containerSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withOpacity(0.3),
                border:
                    Border.all(color: crossColor.withOpacity(0.8), width: 3),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Horizontal Static Line
                  Container(
                      width: containerSize,
                      height: 3,
                      color: crossColor.withOpacity(0.8)),
                  // Vertical Static Line
                  Container(
                      width: 3,
                      height: containerSize,
                      color: crossColor.withOpacity(0.8)),

                  // Water-Level Horizon Reference Line
                  Container(
                    width: containerSize + 30,
                    height: 2,
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withOpacity(0.9),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blueAccent.withOpacity(0.5),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Directional Guidance Arrows (High-Visibility Icons)
            _buildArrow(Icons.keyboard_double_arrow_down, math.pi / 2, tiltY < -1.5,
                Colors.white), // Point DOWN if ball is high
            _buildArrow(Icons.keyboard_double_arrow_up, -math.pi / 2, tiltY > 1.5,
                Colors.white), // Point UP if ball is low

            // Curved Rotation Arrows (VISIBILIDAD EXTRA)
            _buildRotationArrow(
                Icons.rotate_right, Alignment.centerLeft, tiltX < -3.0),
            _buildRotationArrow(
                Icons.rotate_left, Alignment.centerRight, tiltX > 3.0),

            // The Moving Ball (Yellow/Black -> Blue/White)
            Transform.translate(
              offset: Offset(posX, posY),
              child: Container(
                width: ballSize,
                height: ballSize,
                decoration: BoxDecoration(
                  color: ballColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: ballBorderColor, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),

            // Large Success Tag
            if (isLevel)
              Positioned(
                bottom: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.4),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Text(
                    '¡LISTO PARA CAPTURAR!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildArrow(IconData icon, double rotation, bool visible, Color color) {
    return Positioned.fill(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: visible ? 1.0 : 0.0,
        child: Align(
          alignment: _getAlignmentFromRotation(rotation),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: Icon(
              icon,
              color: color,
              size: 38, // Aumentado para visibilidad
              shadows: const [
                Shadow(blurRadius: 8, color: Colors.black),
                Shadow(blurRadius: 4, color: Colors.black45),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRotationArrow(IconData icon, Alignment alignment, bool visible) {
    return Positioned.fill(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: visible ? 1.0 : 0.0,
        child: Align(
          alignment: alignment,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.55),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.6),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 55, // Extra grande para máxima visibilidad
                shadows: const [Shadow(blurRadius: 10, color: Colors.black)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Alignment _getAlignmentFromRotation(double r) {
    if (r == math.pi) return Alignment.centerLeft;
    if (r == 0) return Alignment.centerRight;
    if (r == -math.pi / 2) return Alignment.topCenter;
    return Alignment.bottomCenter;
  }
}

// ========================================
// BOTTLE ALIGNMENT MOLD PAINTER
// ========================================

class BottleMoldPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  BottleMoldPainter({
    this.color = const Color(0xFF4CAF50),
    this.strokeWidth = 6,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bottlePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final capPaint = Paint()..color = const Color(0xFFD32F2F);
    final capLinePaint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..strokeWidth = 2;

    final path = Path();

    double leftX = size.width * 0.20;
    double rightX = size.width * 0.80;
    double topY = 0;
    double cornerRadius = size.width * 0.08;
    double bodyBottomY = size.height * 0.65;
    double neckCurveY = size.height * 0.95;
    double bottomY = size.height;

    double neckWidth = size.width * 0.16;
    double neckLeft = (size.width - neckWidth) / 2;
    double neckRight = neckLeft + neckWidth;

    path.moveTo(leftX, topY + cornerRadius);
    path.quadraticBezierTo(leftX, topY, leftX + cornerRadius, topY);
    path.lineTo(rightX - cornerRadius, topY);
    path.quadraticBezierTo(rightX, topY, rightX, topY + cornerRadius);
    path.lineTo(rightX, bodyBottomY);
    path.quadraticBezierTo(rightX, size.height * 0.7, neckRight, neckCurveY);
    path.lineTo(neckRight, bottomY);
    path.lineTo(neckLeft, bottomY);
    path.lineTo(neckLeft, neckCurveY);
    path.quadraticBezierTo(leftX, size.height * 0.7, leftX, bodyBottomY);
    path.close();

    canvas.drawPath(path, bottlePaint);

    // Red cap
    double capHeight = size.height * 0.05;
    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(neckLeft, bottomY - capHeight, neckWidth, capHeight),
      Radius.circular(size.width * 0.01),
    );
    canvas.drawRRect(capRect, capPaint);

    // Grip lines
    for (int i = 1; i <= 8; i++) {
      double x = neckLeft + (neckWidth / 9) * i;
      canvas.drawLine(
        Offset(x, bottomY - capHeight + 6),
        Offset(x, bottomY - 6),
        capLinePaint,
      );
    }

    // "ALINEA AQUÍ" Text
    final textSpan = TextSpan(
      text: 'ALINEA AQUÍ',
      style: TextStyle(
        color: Colors.white,
        fontSize: size.width * 0.05,
        fontWeight: FontWeight.bold,
        fontStyle: FontStyle.italic,
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(size.width / 2 - textPainter.width / 2, size.height * 0.74),
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

// ========================================
// ACTION BUTTONS (GLOWING)
// ========================================

class PluviometerCaptureButton extends StatelessWidget {
  final bool isTakingPicture;
  final bool isReady;
  final VoidCallback onTap;

  const PluviometerCaptureButton({
    super.key,
    required this.isTakingPicture,
    required this.isReady,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color activeColor = isReady ? Colors.blue : Colors.red;
    final IconData iconData = isReady ? Icons.check : Icons.camera_alt;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 85,
        height: 85,
        decoration: BoxDecoration(
          color: Colors.black45,
          shape: BoxShape.circle,
          border: Border.all(color: activeColor, width: 4),
          boxShadow: [
            BoxShadow(
              color: activeColor.withOpacity(0.4),
              blurRadius: 20,
              spreadRadius: 4,
            ),
            BoxShadow(
              color: activeColor.withOpacity(0.25),
              blurRadius: 40,
              spreadRadius: 10,
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: activeColor.withOpacity(isTakingPicture ? 0.5 : 1.0),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: isTakingPicture
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    )
                  : Icon(iconData, color: Colors.white, size: 30),
            ),
          ),
        ),
      ),
    );
  }
}

class PluviometerCheckmarkButton extends StatelessWidget {
  final VoidCallback onTap;

  const PluviometerCheckmarkButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 85,
        height: 85,
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.15),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.blue, width: 5),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.4),
              blurRadius: 20,
              spreadRadius: 4,
            ),
            BoxShadow(
              color: Colors.blue.withOpacity(0.25),
              blurRadius: 35,
              spreadRadius: 8,
            ),
          ],
        ),
        child: const Center(
          child: Icon(Icons.check, color: Colors.white, size: 40),
        ),
      ),
    );
  }
}

class PluviometerIconButton extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  final String tooltip;

  const PluviometerIconButton({
    super.key,
    required this.icon,
    required this.isActive,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isActive ? Colors.blue.withOpacity(0.8) : Colors.black54,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.85)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}
