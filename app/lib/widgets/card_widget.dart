import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

class CardWidget extends StatelessWidget {
  final GameCard card;
  final double width;

  const CardWidget({super.key, required this.card, this.width = 52});

  Color get _suitColor {
    switch (card.suit) {
      case Suit.coeur:
      case Suit.carreau:
        return const Color(0xFFe63946);
      case Suit.pique:
      case Suit.trefle:
        return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _CardFace(
      label: card.label,
      suit: card.suit,
      color: _suitColor,
      width: width,
      height: width * 1.4,
    );
  }
}

class ShieldCardWidget extends StatelessWidget {
  final GameCard card;
  final double width;

  const ShieldCardWidget({super.key, required this.card, this.width = 52});

  Color get _suitColor {
    switch (card.suit) {
      case Suit.coeur:
      case Suit.carreau:
        return const Color(0xFFe63946);
      case Suit.pique:
      case Suit.trefle:
        return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _CardFace(
      label: card.label,
      suit: card.suit,
      color: _suitColor,
      width: width * 1.4,
      height: width,
    );
  }
}

class _CardFace extends StatelessWidget {
  final String label;
  final Suit suit;
  final Color color;
  final double width;
  final double height;

  const _CardFace({
    required this.label,
    required this.suit,
    required this.color,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final labelHeight = (width < height ? width : height) * 0.28;
    final suitSize = labelHeight * 1.05;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF16213e),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 3, offset: Offset(1, 2)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          VectorGlyphText(text: label, color: color, height: labelHeight),
          SizedBox(
            width: suitSize,
            height: suitSize,
            child: CustomPaint(
              painter: _SuitPainter(suit: suit, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class VectorGlyphText extends StatelessWidget {
  final String text;
  final Color color;
  final double height;
  final double letterSpacing;

  const VectorGlyphText({
    super.key,
    required this.text,
    required this.color,
    required this.height,
    this.letterSpacing = 0.42,
  });

  static const Map<String, List<String>> _glyphs = {
    '0': ['111', '101', '101', '101', '111'],
    '1': ['010', '110', '010', '010', '111'],
    '2': ['111', '001', '111', '100', '111'],
    '3': ['111', '001', '111', '001', '111'],
    '4': ['101', '101', '111', '001', '001'],
    '5': ['111', '100', '111', '001', '111'],
    '6': ['111', '100', '111', '101', '111'],
    '7': ['111', '001', '001', '001', '001'],
    '8': ['111', '101', '111', '101', '111'],
    '9': ['111', '101', '111', '001', '111'],
    'A': ['010', '101', '111', '101', '101'],
    'D': ['110', '101', '101', '101', '110'],
    'J': ['111', '001', '001', '101', '111'],
    'R': ['110', '101', '110', '101', '101'],
  };

  static const int _rowCount = 5;

  static double widthRatioFor(String text, {double letterSpacing = 0.42}) {
    final glyphs = text.toUpperCase().split('');
    if (glyphs.isEmpty) return 0;

    var totalUnits = 0.0;
    for (final glyph in glyphs) {
      totalUnits += (_glyphs[glyph]?.first.length ?? 3).toDouble();
    }

    totalUnits += letterSpacing * (glyphs.length - 1);
    return totalUnits / _rowCount;
  }

  @override
  Widget build(BuildContext context) {
    final safeText = text.toUpperCase();
    return SizedBox(
      width: height * widthRatioFor(safeText, letterSpacing: letterSpacing),
      height: height,
      child: CustomPaint(
        painter: _VectorGlyphPainter(
          text: safeText,
          color: color,
          letterSpacing: letterSpacing,
        ),
      ),
    );
  }
}

class _SuitPainter extends CustomPainter {
  final Suit suit;
  final Color color;

  const _SuitPainter({required this.suit, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    switch (suit) {
      case Suit.coeur:
        _paintHeart(canvas, size, paint);
        break;
      case Suit.carreau:
        _paintDiamond(canvas, size, paint);
        break;
      case Suit.pique:
        _paintSpade(canvas, size, paint);
        break;
      case Suit.trefle:
        _paintClub(canvas, size, paint);
        break;
    }
  }

  void _paintHeart(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;
    final radius = w * 0.19;

    canvas.drawCircle(Offset(w * 0.34, h * 0.32), radius, paint);
    canvas.drawCircle(Offset(w * 0.66, h * 0.32), radius, paint);

    final path = Path()
      ..moveTo(w * 0.16, h * 0.38)
      ..quadraticBezierTo(w * 0.18, h * 0.62, w * 0.50, h * 0.90)
      ..quadraticBezierTo(w * 0.82, h * 0.62, w * 0.84, h * 0.38)
      ..lineTo(w * 0.50, h * 0.62)
      ..close();

    canvas.drawPath(path, paint);
  }

  void _paintDiamond(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..lineTo(w * 0.88, h * 0.50)
      ..lineTo(w * 0.50, h * 0.94)
      ..lineTo(w * 0.12, h * 0.50)
      ..close();

    canvas.drawPath(path, paint);
  }

  void _paintSpade(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;

    final top = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..cubicTo(w * 0.14, h * 0.34, w * 0.10, h * 0.72, w * 0.32, h * 0.72)
      ..cubicTo(w * 0.42, h * 0.72, w * 0.46, h * 0.64, w * 0.50, h * 0.58)
      ..cubicTo(w * 0.54, h * 0.64, w * 0.58, h * 0.72, w * 0.68, h * 0.72)
      ..cubicTo(w * 0.90, h * 0.72, w * 0.86, h * 0.34, w * 0.50, h * 0.06)
      ..close();

    final stem = Path()
      ..moveTo(w * 0.43, h * 0.62)
      ..lineTo(w * 0.57, h * 0.62)
      ..lineTo(w * 0.62, h * 0.92)
      ..lineTo(w * 0.38, h * 0.92)
      ..close();

    final base = Path()
      ..moveTo(w * 0.24, h * 0.92)
      ..quadraticBezierTo(w * 0.50, h * 0.78, w * 0.76, h * 0.92)
      ..close();

    canvas.drawPath(top, paint);
    canvas.drawPath(stem, paint);
    canvas.drawPath(base, paint);
  }

  void _paintClub(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;
    final radius = w * 0.18;

    canvas.drawCircle(Offset(w * 0.50, h * 0.26), radius, paint);
    canvas.drawCircle(Offset(w * 0.32, h * 0.52), radius, paint);
    canvas.drawCircle(Offset(w * 0.68, h * 0.52), radius, paint);

    final stem = Path()
      ..moveTo(w * 0.43, h * 0.52)
      ..lineTo(w * 0.57, h * 0.52)
      ..lineTo(w * 0.62, h * 0.92)
      ..lineTo(w * 0.38, h * 0.92)
      ..close();

    final base = Path()
      ..moveTo(w * 0.24, h * 0.92)
      ..quadraticBezierTo(w * 0.50, h * 0.78, w * 0.76, h * 0.92)
      ..close();

    canvas.drawPath(stem, paint);
    canvas.drawPath(base, paint);
  }

  @override
  bool shouldRepaint(covariant _SuitPainter oldDelegate) {
    return oldDelegate.suit != suit || oldDelegate.color != color;
  }
}

class _VectorGlyphPainter extends CustomPainter {
  final String text;
  final Color color;
  final double letterSpacing;

  const _VectorGlyphPainter({
    required this.text,
    required this.color,
    required this.letterSpacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final glyphs = text.split('');
    if (glyphs.isEmpty) return;

    var totalUnits = 0.0;
    for (final glyph in glyphs) {
      totalUnits += (VectorGlyphText._glyphs[glyph]?.first.length ?? 3)
          .toDouble();
    }
    totalUnits += letterSpacing * (glyphs.length - 1);

    final cell = min(
      size.height / VectorGlyphText._rowCount,
      size.width / totalUnits,
    );
    final paintWidth = totalUnits * cell;
    final paintHeight = VectorGlyphText._rowCount * cell;
    var cursorX = (size.width - paintWidth) / 2;
    final startY = (size.height - paintHeight) / 2;
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    for (final glyph in glyphs) {
      final rows =
          VectorGlyphText._glyphs[glyph] ?? VectorGlyphText._glyphs['0']!;
      final glyphWidth = rows.first.length;

      for (int row = 0; row < rows.length; row++) {
        int? runStart;
        for (int col = 0; col <= glyphWidth; col++) {
          final isBit = col < glyphWidth && rows[row][col] == '1';
          if (isBit && runStart == null) {
            runStart = col;
          } else if (!isBit && runStart != null) {
            final y = startY + row * cell + cell / 2;
            final x0 = cursorX + runStart * cell + cell / 2;
            final x1 = cursorX + col * cell - cell / 2;
            canvas.drawLine(Offset(x0, y), Offset(x1, y), strokePaint);
            runStart = null;
          }
        }
      }

      cursorX += glyphWidth * cell + letterSpacing * cell;
    }
  }

  @override
  bool shouldRepaint(covariant _VectorGlyphPainter oldDelegate) {
    return oldDelegate.text != text ||
        oldDelegate.color != color ||
        oldDelegate.letterSpacing != letterSpacing;
  }
}

class FaceDownCardWidget extends StatelessWidget {
  final double width;

  const FaceDownCardWidget({super.key, this.width = 52});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: width * 1.4,
      decoration: BoxDecoration(
        color: const Color(0xFF0f3460),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 3, offset: Offset(1, 2)),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.question_mark_rounded,
          size: width * 0.46,
          color: Colors.white38,
        ),
      ),
    );
  }
}

class FaceDownShieldCardWidget extends StatelessWidget {
  final double width;

  const FaceDownShieldCardWidget({super.key, this.width = 52});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width * 1.4,
      height: width,
      decoration: BoxDecoration(
        color: const Color(0xFF0f3460),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 3, offset: Offset(1, 2)),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.question_mark_rounded,
          size: width * 0.46,
          color: Colors.white38,
        ),
      ),
    );
  }
}
