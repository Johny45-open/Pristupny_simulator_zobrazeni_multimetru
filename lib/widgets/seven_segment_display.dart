import 'package:flutter/material.dart';

// Kopie z Mluvici_kalkulacka/lib/widgets.dart:82 s doplněním O/L pro OL
class CustomSegmentDisplay extends StatelessWidget {
  final String value;
  final double size;
  final int characterCount;
  final double characterSpacing;
  final bool isSixteenSegment;
  final Color enabledColor;
  final Color disabledColor;

  const CustomSegmentDisplay({
    super.key,
    required this.value,
    this.size = 24,
    this.characterCount = 4,
    this.characterSpacing = 8,
    this.isSixteenSegment = false,
    this.enabledColor = Colors.redAccent,
    this.disabledColor = const Color(0x30FF5252),
  });

  @override
  Widget build(BuildContext context) {
    List<_SegmentCharData> chars = [];
    int valIdx = 0;
    // Zpracuj zprava? Pro OL chceme zarovnání vpravo, takže doplníme zleva.
    // Jednoduše: value je již zarovnaný řetězec, doplníme mezerami vlevo.
    // Rozklad na znaky s tečkou
    final rawChars = <_SegmentCharData>[];
    while (valIdx < value.length) {
      String char = value[valIdx];
      bool hasDot = false;
      bool overline = false;
      if (valIdx + 1 < value.length && value[valIdx + 1] == '.') {
        hasDot = true;
        valIdx++;
      }
      if (valIdx + 1 < value.length && value[valIdx + 1] == '\u0305') {
        overline = true;
        valIdx++;
      }
      rawChars.add(_SegmentCharData(char, hasDot, overline));
      valIdx++;
    }
    // Zarovnání vpravo: doplň mezerami vlevo
    while (rawChars.length < characterCount) {
      rawChars.insert(0, _SegmentCharData(' ', false, false));
    }
    // Oříznutí zprava pokud přetéká (nemělo by)
    if (rawChars.length > characterCount) {
      rawChars.removeRange(0, rawChars.length - characterCount);
    }
    chars = rawChars;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(characterCount, (index) {
        return Padding(
          padding: EdgeInsets.only(
            right: index == characterCount - 1 ? 0 : characterSpacing,
          ),
          child: SizedBox(
            width: size * 1.5,
            height: size * 1.8,
            child: CustomPaint(
              painter: _CustomSevenSegmentPainter(
                chars[index].char,
                chars[index].hasDot,
                chars[index].overline,
                enabledColor,
                disabledColor,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _SegmentCharData {
  final String char;
  final bool hasDot;
  final bool overline;
  _SegmentCharData(this.char, this.hasDot, this.overline);
}

class _CustomSevenSegmentPainter extends CustomPainter {
  final String char;
  final bool showDot;
  final bool overline;
  final Color enabledColor;
  final Color disabledColor;

  _CustomSevenSegmentPainter(
    this.char,
    this.showDot,
    this.overline,
    this.enabledColor,
    this.disabledColor,
  );

  static const Map<String, List<bool>> _map = {
    '0': [true, true, true, true, true, true, false],
    '1': [false, true, true, false, false, false, false],
    '2': [true, true, false, true, true, false, true],
    '3': [true, true, true, true, false, false, true],
    '4': [false, true, true, false, false, true, true],
    '5': [true, false, true, true, false, true, true],
    '6': [true, false, true, true, true, true, true],
    '7': [true, true, true, false, false, false, false],
    '8': [true, true, true, true, true, true, true],
    '9': [true, true, true, true, false, true, true],
    '-': [false, false, false, false, false, false, true],
    'O': [true, true, true, true, true, true, false],
    'L': [false, false, false, true, true, true, false],
    ' ': [false, false, false, false, false, false, false],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final segments = _map[char.toUpperCase()] ?? List.filled(7, false);
    final w = size.width / 1.5;
    final h = size.height;
    final thickness = w * 0.15;

    void draw(int index, Offset p1, Offset p2) {
      final paint = Paint()
        ..color = segments[index] ? enabledColor : disabledColor
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, paint);
    }

    draw(0, Offset(thickness, 0), Offset(w - thickness, 0));
    draw(1, Offset(w, thickness), Offset(w, h / 2 - thickness / 2));
    draw(2, Offset(w, h / 2 + thickness / 2), Offset(w, h - thickness));
    draw(3, Offset(thickness, h), Offset(w - thickness, h));
    draw(4, Offset(0, h / 2 + thickness / 2), Offset(0, h - thickness));
    draw(5, Offset(0, thickness), Offset(0, h / 2 - thickness / 2));
    draw(6, Offset(thickness, h / 2), Offset(w - thickness, h / 2));

    if (overline) {
      final barPaint = Paint()
        ..color = enabledColor
        ..strokeWidth = thickness * 0.75
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, 0), Offset(size.width, 0), barPaint);
    }

    final dotPaint = Paint()..color = showDot ? enabledColor : disabledColor;
    canvas.drawCircle(Offset(w + thickness * 1.5, h), thickness * 0.8, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
