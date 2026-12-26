// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

enum ToolIconKind {
  hammer,
  pliers,
  screwdriver,
  saw,
  hacksaw,
  jigsaw,
  drill,
  rotaryHammer,
  demolitionHammer,
  impactDriver,
  wrench,
  file,
  clamp,
  vise,
  brush,
  plane,
  workbench,
  miterBox,
  sandingBlock,
  angleGrinder,
  welder,
  sander,
  chisel,
  sandpaper,
}

/// Local semantic icon set for common inventory tools.
class ToolIconLibrary {
  const ToolIconLibrary._();

  static Color colorFor(ToolIconKind kind) => switch (kind) {
    ToolIconKind.hammer => const Color(0xffc97c35),
    ToolIconKind.pliers => const Color(0xffe66e49),
    ToolIconKind.screwdriver => const Color(0xffe1a632),
    ToolIconKind.saw => const Color(0xff57946b),
    ToolIconKind.hacksaw => const Color(0xffd85c50),
    ToolIconKind.jigsaw => const Color(0xffe6a728),
    ToolIconKind.drill => const Color(0xff268f99),
    ToolIconKind.rotaryHammer => const Color(0xffe27835),
    ToolIconKind.demolitionHammer => const Color(0xff805ba9),
    ToolIconKind.impactDriver => const Color(0xff3973c3),
    ToolIconKind.wrench => const Color(0xff4c8398),
    ToolIconKind.file => const Color(0xffad6e3f),
    ToolIconKind.clamp => const Color(0xff628f62),
    ToolIconKind.vise => const Color(0xff536c7d),
    ToolIconKind.brush => const Color(0xffa45d37),
    ToolIconKind.plane => const Color(0xffbc8a43),
    ToolIconKind.workbench => const Color(0xffa8733e),
    ToolIconKind.miterBox => const Color(0xffb67d45),
    ToolIconKind.sandingBlock => const Color(0xffc09a65),
    ToolIconKind.angleGrinder => const Color(0xffd45148),
    ToolIconKind.welder => const Color(0xff4881b2),
    ToolIconKind.sander => const Color(0xffd1a42f),
    ToolIconKind.chisel => const Color(0xffa86c3b),
    ToolIconKind.sandpaper => const Color(0xffb99568),
  };

  static ToolIconKind? resolve(Map<String, Object?> tool) {
    final text = [
      tool['type_name_de'] ?? tool['name_de'],
      tool['type_name_bg'] ?? tool['name_bg'],
      tool['type_name_en'] ?? tool['name_en'],
      tool['category'],
    ].whereType<String>().join(' ').toLowerCase();

    if (_contains(text, const [
      'hacksaw',
      'metal saw',
      'metallsäge',
      'metallsage',
      'bügelsäge',
      'bugelsage',
      'ножовка',
    ])) {
      return ToolIconKind.hacksaw;
    }
    if (_contains(text, const [
      'jigsaw',
      'stichsäge',
      'stichsage',
      'зеге',
      'лобзик',
    ])) {
      return ToolIconKind.jigsaw;
    }
    if (_contains(text, const [
      'mitre box',
      'miter box',
      'gehrungslade',
      'mitre guide',
      'miter guide',
    ])) {
      return ToolIconKind.miterBox;
    }
    if (_contains(text, const [
      'sanding block',
      'cork block',
      'schleifklotz',
      'korkklotz',
      'шлифовъчно трупче',
    ])) {
      return ToolIconKind.sandingBlock;
    }
    if (_contains(text, const [
      'rotary hammer',
      'perforator',
      'bohrhammer',
      'перфоратор',
      'ударна бормашина',
    ])) {
      return ToolIconKind.rotaryHammer;
    }
    if (_contains(text, const [
      'demolition hammer',
      'jackhammer',
      'jack hammer',
      'breaker hammer',
      'demo hammer',
      'abbruchhammer',
      'stemmhammer',
      'meißelhammer',
      'meisselhammer',
      'къртач',
      'къртачен чук',
    ])) {
      return ToolIconKind.demolitionHammer;
    }
    if (_contains(text, const [
      'impact driver',
      'power screwdriver',
      'screw gun',
      'schlagschrauber',
      'drehschlagschrauber',
      'akkuschrauber',
      'винтоверт',
      'шуруповерт',
    ])) {
      return ToolIconKind.impactDriver;
    }
    if (_contains(text, const [
      'angle grinder',
      'winkelschleifer',
      'ъглошлайф',
      'ъглова шлайфмашина',
      'болгарка',
    ])) {
      return ToolIconKind.angleGrinder;
    }
    if (_contains(text, const [
      'sandpaper',
      'abrasive paper',
      'schleifpapier',
      'sandpapier',
      'шкурка',
      'наждачна хартия',
    ])) {
      return ToolIconKind.sandpaper;
    }
    if (_contains(text, const [
      'welder',
      'welding machine',
      'schweißgerät',
      'schweissgeraet',
      'електрожен',
      'заваръчен апарат',
    ])) {
      return ToolIconKind.welder;
    }
    if (_contains(text, const [
      'sander',
      'sanding machine',
      'schleifmaschine',
      'шлайфмашин',
      'шлифмашин',
    ])) {
      return ToolIconKind.sander;
    }
    if (_contains(text, const [
      'brush',
      'wire brush',
      'handkarde',
      'bürste',
      'buerste',
      'четка',
    ])) {
      return ToolIconKind.brush;
    }
    if (_contains(text, const ['wood plane', 'plane', 'hobel', 'ренде'])) {
      return ToolIconKind.plane;
    }
    if (_contains(text, const ['chisel', 'meißel', 'meissel', 'длет'])) {
      return ToolIconKind.chisel;
    }
    if (_contains(text, const [
      'workbench',
      'werkbank',
      'тезгях',
      'работна маса',
    ])) {
      return ToolIconKind.workbench;
    }
    if (_contains(text, const ['vise', 'schraubstock', 'менгеме']) ||
        RegExp(r'(^|[^a-z])vice([^a-z]|$)').hasMatch(text)) {
      return ToolIconKind.vise;
    }
    if (_contains(text, const [
      'clamp',
      'zwinge',
      'feilkloben',
      'стяга',
      'скоба',
    ])) {
      return ToolIconKind.clamp;
    }
    if (_contains(text, const [
      'screwdriver',
      'schraubendreher',
      'отвертк',
      'screw driver',
    ])) {
      return ToolIconKind.screwdriver;
    }
    if (_contains(text, const ['plier', 'zange', 'клещ'])) {
      return ToolIconKind.pliers;
    }
    if (_contains(text, const ['hammer', 'чук'])) {
      return ToolIconKind.hammer;
    }
    if (_contains(text, const [
      'saw',
      'säge',
      'sägeblatt',
      'laubsäge',
      'laubsage',
      'трион',
    ])) {
      return ToolIconKind.saw;
    }
    if (_contains(text, const [
      'drill',
      'bohrer',
      'bohrmaschine',
      'бормашин',
      'свредл',
    ])) {
      return ToolIconKind.drill;
    }
    if (_contains(text, const [
      'wrench',
      'spanner',
      'schlüssel',
      'schluessel',
      'гаечен ключ',
      'ключ',
    ])) {
      return ToolIconKind.wrench;
    }
    if (_contains(text, const [
      'file',
      'rasp',
      'feile',
      'raspel',
      'пила',
      'рашпил',
    ])) {
      return ToolIconKind.file;
    }
    return null;
  }

  static bool _contains(String value, List<String> terms) =>
      terms.any(value.contains);
}

class ToolIcon extends StatelessWidget {
  const ToolIcon({super.key, required this.kind, required this.color});

  final ToolIconKind kind;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(34),
    painter: _ToolGlyphPainter(kind, color),
  );
}

/// Original, material-inspired tool drawings sized for the compact inventory
/// cards. Warm wood and cool steel details follow the illustrations in the
/// supplied inventory while keeping every silhouette distinct at small sizes.
class _ToolGlyphPainter extends CustomPainter {
  const _ToolGlyphPainter(this.kind, this.accent);

  final ToolIconKind kind;
  final Color accent;

  static const _outlineColor = Color(0xff263640);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 36, size.height / 36);

    final outline = Paint()
      ..color = _outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final steel = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xfff0f3f5), Color(0xff9aa9b2), Color(0xffd7e0e5)],
      ).createShader(const Rect.fromLTWH(0, 0, 36, 36));
    final wood = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff8e512d), Color(0xffd99b58), Color(0xfff0c47c)],
      ).createShader(const Rect.fromLTWH(0, 0, 36, 36));
    final grip = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(accent, Colors.white, .24)!,
          accent,
          Color.lerp(accent, Colors.black, .16)!,
        ],
      ).createShader(const Rect.fromLTWH(0, 0, 36, 36));
    final darkMetal = Paint()..color = const Color(0xff52616b);

    void outlinedPath(Path path, Paint fill) {
      canvas.drawPath(path, fill);
      canvas.drawPath(path, outline);
    }

    void rounded(Rect rect, Paint fill, [double radius = 4]) {
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
      canvas.drawRRect(shape, fill);
      canvas.drawRRect(shape, outline);
    }

    void circle(Offset center, double radius, Paint fill) {
      canvas.drawCircle(center, radius, fill);
      canvas.drawCircle(center, radius, outline);
    }

    void line(
      Offset a,
      Offset b, [
      Color color = _outlineColor,
      double width = 2,
    ]) {
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    switch (kind) {
      case ToolIconKind.hammer:
        outlinedPath(
          Path()
            ..moveTo(14, 13)
            ..lineTo(18, 12)
            ..lineTo(23, 31)
            ..lineTo(19, 32)
            ..close(),
          wood,
        );
        rounded(const Rect.fromLTWH(3.5, 5, 15, 10), steel, 2.4);
        outlinedPath(
          Path()
            ..moveTo(17, 5)
            ..lineTo(23, 3.5)
            ..quadraticBezierTo(29, 3, 32, 7)
            ..lineTo(29, 10)
            ..lineTo(23, 8.5)
            ..lineTo(18, 13)
            ..close(),
          steel,
        );
        line(const Offset(7, 7), const Offset(7, 13), Colors.white70, 1);
        line(
          const Offset(20, 17),
          const Offset(22, 27),
          const Color(0xffa9703c),
          1,
        );
        break;
      case ToolIconKind.pliers:
        outlinedPath(
          Path()
            ..moveTo(14, 16)
            ..lineTo(17, 18)
            ..lineTo(12, 31)
            ..lineTo(8, 32)
            ..lineTo(10, 21)
            ..close(),
          grip,
        );
        outlinedPath(
          Path()
            ..moveTo(19, 16)
            ..lineTo(17, 18)
            ..lineTo(23, 31)
            ..lineTo(27, 32)
            ..lineTo(25, 21)
            ..close(),
          grip,
        );
        outlinedPath(
          Path()
            ..moveTo(14, 16)
            ..lineTo(9, 12)
            ..lineTo(5, 5)
            ..lineTo(8, 3.5)
            ..lineTo(17, 12)
            ..close(),
          steel,
        );
        outlinedPath(
          Path()
            ..moveTo(19, 16)
            ..lineTo(24, 12)
            ..lineTo(28, 5)
            ..lineTo(25, 3.5)
            ..lineTo(16, 12)
            ..close(),
          steel,
        );
        circle(const Offset(16.5, 15.5), 3.1, grip);
        circle(const Offset(16.5, 15.5), .7, steel);
        break;
      case ToolIconKind.screwdriver:
        rounded(const Rect.fromLTWH(10, 3, 16, 12), grip, 5);
        rounded(const Rect.fromLTWH(14.5, 13, 7, 15), steel, 2);
        outlinedPath(
          Path()
            ..moveTo(14.5, 27)
            ..lineTo(21.5, 27)
            ..lineTo(18, 33)
            ..close(),
          darkMetal,
        );
        line(const Offset(13, 6), const Offset(23, 6), Colors.white70, 1.2);
        line(const Offset(12, 10), const Offset(24, 10), Colors.white54, 1);
        break;
      case ToolIconKind.saw:
        outlinedPath(
          Path()
            ..moveTo(10, 7)
            ..lineTo(33, 4)
            ..lineTo(29, 24)
            ..lineTo(11, 20)
            ..lineTo(8, 17)
            ..lineTo(6, 20)
            ..lineTo(4, 17)
            ..lineTo(2.5, 19)
            ..lineTo(3, 13)
            ..close(),
          steel,
        );
        outlinedPath(
          Path()
            ..moveTo(10, 16)
            ..lineTo(4, 17)
            ..quadraticBezierTo(1, 21, 4, 26)
            ..lineTo(11, 31)
            ..quadraticBezierTo(14, 32, 16, 29)
            ..lineTo(13, 20)
            ..close(),
          grip,
        );
        line(const Offset(14, 24), const Offset(27, 27), Colors.white70, 1);
        break;
      case ToolIconKind.hacksaw:
        outlinedPath(
          Path()
            ..moveTo(9, 28)
            ..lineTo(9, 12)
            ..quadraticBezierTo(9, 4, 17, 4)
            ..lineTo(27, 4)
            ..quadraticBezierTo(31, 4, 31, 8)
            ..lineTo(31, 12),
          steel,
        );
        line(const Offset(15, 26), const Offset(29, 26), _outlineColor, 1.4);
        rounded(const Rect.fromLTWH(5, 22, 12, 9), grip, 3);
        for (var x = 18.0; x <= 27; x += 3) {
          line(Offset(x, 24.7), Offset(x + 1, 27.3), Colors.white70, .8);
        }
        break;
      case ToolIconKind.jigsaw:
        rounded(const Rect.fromLTWH(8, 6, 19, 15), grip, 5);
        rounded(const Rect.fromLTWH(12, 4, 11, 5), darkMetal, 2.5);
        circle(const Offset(13, 13), 1.5, steel);
        rounded(const Rect.fromLTWH(6, 21, 25, 4), darkMetal, 1.5);
        line(const Offset(21, 22), const Offset(21, 31), steel.color, 1.5);
        line(const Offset(18, 31), const Offset(24, 31), _outlineColor, 1.5);
        break;
      case ToolIconKind.drill:
        rounded(const Rect.fromLTWH(4, 6, 22, 14), grip, 5);
        outlinedPath(
          Path()
            ..moveTo(10, 18)
            ..lineTo(20, 18)
            ..lineTo(19, 29)
            ..lineTo(15, 32)
            ..lineTo(11, 29)
            ..close(),
          darkMetal,
        );
        rounded(const Rect.fromLTWH(24, 10, 7, 6), steel, 2);
        line(const Offset(31, 13), const Offset(35, 13), _outlineColor, 1.7);
        circle(const Offset(9, 10), 1.2, steel);
        line(const Offset(8, 18), const Offset(20, 18), Colors.white60, 1);
        break;
      case ToolIconKind.rotaryHammer:
        rounded(const Rect.fromLTWH(4, 7, 20, 13), grip, 4);
        rounded(const Rect.fromLTWH(21, 10, 10, 7), steel, 2);
        line(
          const Offset(30, 13.5),
          const Offset(35, 13.5),
          _outlineColor,
          1.8,
        );
        outlinedPath(
          Path()
            ..moveTo(9, 18)
            ..lineTo(17, 18)
            ..lineTo(18, 30)
            ..lineTo(14, 33)
            ..lineTo(10, 30)
            ..close(),
          darkMetal,
        );
        line(const Offset(7, 9), const Offset(18, 9), Colors.white70, 1);
        break;
      case ToolIconKind.demolitionHammer:
        rounded(const Rect.fromLTWH(11, 5, 14, 18), grip, 4);
        rounded(const Rect.fromLTWH(7, 9, 5, 7), darkMetal, 2);
        rounded(const Rect.fromLTWH(24, 9, 5, 7), darkMetal, 2);
        line(const Offset(18, 21), const Offset(18, 31), steel.color, 3);
        outlinedPath(
          Path()
            ..moveTo(15, 30)
            ..lineTo(21, 30)
            ..lineTo(18, 35)
            ..close(),
          darkMetal,
        );
        circle(const Offset(18, 11), 2, steel);
        break;
      case ToolIconKind.impactDriver:
        rounded(const Rect.fromLTWH(4, 7, 22, 13), grip, 5);
        rounded(const Rect.fromLTWH(24, 10, 7, 6), steel, 2);
        line(const Offset(31, 13), const Offset(35, 13), _outlineColor, 1.8);
        outlinedPath(
          Path()
            ..moveTo(10, 18)
            ..lineTo(19, 18)
            ..lineTo(20, 27)
            ..lineTo(16, 31)
            ..lineTo(12, 28)
            ..close(),
          darkMetal,
        );
        rounded(const Rect.fromLTWH(10, 28, 12, 4), grip, 1.5);
        break;
      case ToolIconKind.wrench:
        outlinedPath(
          Path()
            ..moveTo(7, 7)
            ..quadraticBezierTo(12, 2, 17, 7)
            ..lineTo(13, 11)
            ..lineTo(31, 27)
            ..quadraticBezierTo(33, 30, 30, 32)
            ..quadraticBezierTo(28, 34, 26, 31)
            ..lineTo(10, 14)
            ..lineTo(6, 18)
            ..quadraticBezierTo(1, 12, 7, 7)
            ..close(),
          steel,
        );
        circle(const Offset(29, 29), 1.4, darkMetal);
        break;
      case ToolIconKind.file:
        rounded(const Rect.fromLTWH(11, 4, 14, 21), steel, 3);
        outlinedPath(
          Path()
            ..moveTo(12, 23)
            ..lineTo(24, 23)
            ..lineTo(23, 31)
            ..quadraticBezierTo(18, 34, 13, 31)
            ..close(),
          grip,
        );
        for (var y = 8.0; y <= 20; y += 3) {
          line(Offset(13, y), Offset(23, y + 1), const Color(0xff74828a), .9);
        }
        break;
      case ToolIconKind.clamp:
        outlinedPath(
          Path()
            ..moveTo(28, 6)
            ..lineTo(18, 4)
            ..cubicTo(8, 3, 4, 9, 4, 17)
            ..cubicTo(4, 25, 9, 31, 18, 30)
            ..lineTo(28, 28),
          grip,
        );
        line(const Offset(16, 17), const Offset(32, 17), steel.color, 2.2);
        rounded(const Rect.fromLTWH(27, 13, 4, 8), steel, 1.5);
        line(const Offset(31, 17), const Offset(31, 27), _outlineColor, 2);
        line(const Offset(28, 27), const Offset(34, 27), _outlineColor, 2);
        break;
      case ToolIconKind.vise:
        rounded(const Rect.fromLTWH(4, 8, 28, 7), grip, 2);
        rounded(const Rect.fromLTWH(6, 13, 8, 8), steel, 1.5);
        rounded(const Rect.fromLTWH(23, 13, 7, 8), steel, 1.5);
        line(const Offset(14, 17), const Offset(23, 17), _outlineColor, 2);
        line(const Offset(18, 17), const Offset(18, 26), _outlineColor, 2);
        line(const Offset(13, 26), const Offset(24, 26), _outlineColor, 2);
        line(const Offset(18, 26), const Offset(18, 31), _outlineColor, 2);
        line(const Offset(12, 31), const Offset(25, 31), _outlineColor, 2);
        circle(const Offset(14, 17), 1, grip);
        break;
      case ToolIconKind.brush:
        rounded(const Rect.fromLTWH(10, 14, 16, 9), wood, 2);
        outlinedPath(
          Path()
            ..moveTo(10, 14)
            ..lineTo(26, 14)
            ..lineTo(24, 6)
            ..lineTo(12, 6)
            ..close(),
          darkMetal,
        );
        for (var x = 13.0; x <= 23; x += 3) {
          line(Offset(x, 7), Offset(x + 1, 2), const Color(0xff70462e), 1.2);
        }
        line(const Offset(13, 17), const Offset(23, 17), Colors.white70, 1);
        break;
      case ToolIconKind.plane:
        outlinedPath(
          Path()
            ..moveTo(4, 17)
            ..lineTo(31, 17)
            ..lineTo(28, 27)
            ..lineTo(7, 27)
            ..close(),
          wood,
        );
        rounded(const Rect.fromLTWH(12, 8, 12, 10), grip, 4);
        rounded(const Rect.fromLTWH(14, 14, 7, 5), steel, 1.5);
        line(
          const Offset(8, 22),
          const Offset(27, 22),
          const Color(0xff8c5a31),
          1,
        );
        break;
      case ToolIconKind.workbench:
        rounded(const Rect.fromLTWH(3, 7, 30, 7), wood, 2);
        rounded(const Rect.fromLTWH(7, 14, 4, 16), grip, 1.5);
        rounded(const Rect.fromLTWH(25, 14, 4, 16), grip, 1.5);
        line(const Offset(9, 24), const Offset(27, 24), _outlineColor, 2);
        rounded(const Rect.fromLTWH(11, 11, 8, 5), darkMetal, 1.5);
        line(const Offset(14, 8), const Offset(28, 8), Colors.white70, 1);
        break;
      case ToolIconKind.miterBox:
        outlinedPath(
          Path()
            ..moveTo(4, 11)
            ..lineTo(32, 11)
            ..lineTo(29, 29)
            ..lineTo(7, 29)
            ..close(),
          wood,
        );
        line(const Offset(11, 11), const Offset(15, 29), _outlineColor, 2);
        line(const Offset(25, 11), const Offset(21, 29), _outlineColor, 2);
        line(
          const Offset(7, 18),
          const Offset(29, 18),
          const Color(0xffefc27d),
          1,
        );
        break;
      case ToolIconKind.sandingBlock:
        outlinedPath(
          Path()
            ..moveTo(7, 11)
            ..lineTo(26, 8)
            ..lineTo(31, 13)
            ..lineTo(27, 26)
            ..lineTo(8, 29)
            ..lineTo(4, 24)
            ..close(),
          grip,
        );
        line(const Offset(8, 23), const Offset(27, 20), Colors.white70, 1.1);
        for (final point in const [
          Offset(11, 15),
          Offset(17, 14),
          Offset(23, 13),
          Offset(13, 20),
          Offset(20, 19),
        ]) {
          circle(point, .65, darkMetal);
        }
        break;
      case ToolIconKind.angleGrinder:
        rounded(const Rect.fromLTWH(4, 7, 17, 12), grip, 4);
        outlinedPath(
          Path()
            ..moveTo(9, 17)
            ..lineTo(19, 17)
            ..lineTo(18, 28)
            ..lineTo(14, 31)
            ..lineTo(10, 28)
            ..close(),
          darkMetal,
        );
        circle(const Offset(25, 22), 8, steel);
        circle(const Offset(25, 22), 3, darkMetal);
        line(const Offset(20, 15), const Offset(28, 9), _outlineColor, 3);
        break;
      case ToolIconKind.welder:
        rounded(const Rect.fromLTWH(5, 5, 22, 25), grip, 3);
        rounded(const Rect.fromLTWH(9, 9, 14, 8), darkMetal, 2);
        rounded(const Rect.fromLTWH(11, 11, 10, 4), steel, 1);
        circle(const Offset(11, 23), 2, steel);
        circle(const Offset(21, 23), 2, steel);
        line(const Offset(27, 11), const Offset(32, 14), _outlineColor, 2);
        line(const Offset(32, 14), const Offset(29, 21), _outlineColor, 2);
        line(const Offset(29, 21), const Offset(33, 29), _outlineColor, 2);
        break;
      case ToolIconKind.sander:
        rounded(const Rect.fromLTWH(8, 5, 20, 15), grip, 6);
        rounded(const Rect.fromLTWH(12, 7, 12, 5), darkMetal, 2.5);
        line(const Offset(6, 22), const Offset(31, 22), _outlineColor, 2);
        rounded(const Rect.fromLTWH(8, 23, 22, 5), steel, 1.8);
        for (var x = 12.0; x <= 25; x += 5) {
          circle(Offset(x, 25.5), .6, darkMetal);
        }
        break;
      case ToolIconKind.chisel:
        rounded(const Rect.fromLTWH(11, 3, 14, 10), wood, 4);
        rounded(const Rect.fromLTWH(14, 12, 8, 15), steel, 2);
        outlinedPath(
          Path()
            ..moveTo(14, 26)
            ..lineTo(22, 26)
            ..lineTo(18, 34)
            ..close(),
          steel,
        );
        line(const Offset(13, 7), const Offset(23, 7), Colors.white70, 1);
        break;
      case ToolIconKind.sandpaper:
        outlinedPath(
          Path()
            ..moveTo(7, 5)
            ..lineTo(23, 5)
            ..lineTo(30, 12)
            ..lineTo(30, 30)
            ..lineTo(7, 30)
            ..close(),
          grip,
        );
        outlinedPath(
          Path()
            ..moveTo(23, 5)
            ..lineTo(23, 12)
            ..lineTo(30, 12),
          steel,
        );
        for (final point in const [
          Offset(12, 14),
          Offset(18, 17),
          Offset(24, 15),
          Offset(13, 23),
          Offset(20, 25),
          Offset(25, 22),
        ]) {
          circle(point, .7, darkMetal);
        }
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ToolGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.accent != accent;
}
