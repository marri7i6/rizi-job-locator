import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../core/app_theme.dart';

class SignaturePadController extends ChangeNotifier {
  final List<List<Offset>> _strokes = [];

  bool get isEmpty =>
      _strokes.isEmpty || _strokes.every((stroke) => stroke.isEmpty);

  List<List<Offset>> get strokes => _strokes;

  void startStroke(Offset point) {
    _strokes.add([point]);
    notifyListeners();
  }

  void addPoint(Offset point) {
    if (_strokes.isEmpty) {
      _strokes.add([point]);
    } else {
      _strokes.last.add(point);
    }
    notifyListeners();
  }

  void endStroke() {
    notifyListeners();
  }

  void clear() {
    _strokes.clear();
    notifyListeners();
  }

  /// Exports the finger signature as a clean white-background PNG ready for
  /// local save and Firebase Storage upload.
  Future<Uint8List?> toPngBytes(Size canvasSize) async {
    if (isEmpty) return null;
    final double w = canvasSize.width <= 0 ? 600 : canvasSize.width;
    final double h = canvasSize.height <= 0 ? 220 : canvasSize.height;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w, h));

    // Clean white background for exported signature PNG
    final bgPaint = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Draw subtle baseline
    final linePaint = Paint()
      ..color = AppTheme.cardBorder
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(16, h - 24),
      Offset(w - 16, h - 24),
      linePaint,
    );

    // Draw signature strokes
    final strokePaint = Paint()
      ..color = AppTheme.inkBlack
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in _strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          stroke.first,
          1.8,
          Paint()..color = AppTheme.inkBlack,
        );
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        final prev = stroke[i - 1];
        final curr = stroke[i];
        final mid = Offset((prev.dx + curr.dx) / 2, (prev.dy + curr.dy) / 2);
        path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
      }
      path.lineTo(stroke.last.dx, stroke.last.dy);
      canvas.drawPath(path, strokePaint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(w.ceil(), h.ceil());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }
}

/// Reusable interactive finger signature pad widget.
class SignaturePadWidget extends StatelessWidget {
  final SignaturePadController controller;
  final double height;

  const SignaturePadWidget({
    super.key,
    required this.controller,
    this.height = 170,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryNavy.withValues(alpha: 0.4)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) =>
              controller.startStroke(details.localPosition),
          onPanUpdate: (details) => controller.addPoint(details.localPosition),
          onPanEnd: (_) => controller.endStroke(),
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _SignaturePainter(controller.strokes),
                child: controller.isEmpty
                    ? const Center(
                        child: Text(
                          'Sign Here with Finger',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    : const SizedBox.expand(),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;

  _SignaturePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final baselinePaint = Paint()
      ..color = AppTheme.cardBorder
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(16, size.height - 24),
      Offset(size.width - 16, size.height - 24),
      baselinePaint,
    );

    final paint = Paint()
      ..color = AppTheme.inkBlack
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          stroke.first,
          1.8,
          Paint()..color = AppTheme.inkBlack,
        );
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        final prev = stroke[i - 1];
        final curr = stroke[i];
        final mid = Offset((prev.dx + curr.dx) / 2, (prev.dy + curr.dy) / 2);
        path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
      }
      path.lineTo(stroke.last.dx, stroke.last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
