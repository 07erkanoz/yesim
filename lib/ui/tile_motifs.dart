part of 'tile_art.dart';

// Durak taş modelleri: aynı 42 yüzlük yapı, tamamen farklı semboller.
// Sayı takımları (1-9) sayılabilir motiflerle, onur taşları her modele özel
// 15 ayrı simgeyle çizilir.

const _honorIcons = <String, List<IconData>>{
  'bahce': [
    Icons.emoji_nature_rounded, Icons.bug_report_rounded, Icons.local_florist_rounded, Icons.spa_rounded,
    Icons.eco_rounded, Icons.park_rounded, Icons.filter_vintage_rounded, Icons.grass_rounded, Icons.forest_rounded,
    Icons.yard_rounded, Icons.water_drop_rounded, Icons.wb_sunny_rounded, Icons.cloud_rounded, Icons.cottage_rounded,
    Icons.pest_control_rounded,
  ],
  'deniz': [
    Icons.set_meal_rounded, Icons.phishing_rounded, Icons.sailing_rounded, Icons.anchor_rounded, Icons.waves_rounded,
    Icons.beach_access_rounded, Icons.kayaking_rounded, Icons.surfing_rounded, Icons.scuba_diving_rounded,
    Icons.directions_boat_rounded, Icons.tsunami_rounded, Icons.water_rounded, Icons.pool_rounded,
    Icons.flutter_dash_rounded, Icons.water_drop_rounded,
  ],
  'ziyafet': [
    Icons.cake_rounded, Icons.icecream_rounded, Icons.emoji_food_beverage_rounded, Icons.bakery_dining_rounded,
    Icons.local_pizza_rounded, Icons.ramen_dining_rounded, Icons.cookie_rounded, Icons.coffee_rounded,
    Icons.kebab_dining_rounded, Icons.rice_bowl_rounded, Icons.egg_rounded, Icons.soup_kitchen_rounded,
    Icons.breakfast_dining_rounded, Icons.tapas_rounded, Icons.local_cafe_rounded,
  ],
  'gokyuzu': [
    Icons.star_rounded, Icons.nights_stay_rounded, Icons.dark_mode_rounded, Icons.rocket_launch_rounded,
    Icons.satellite_alt_rounded, Icons.public_rounded, Icons.ac_unit_rounded, Icons.bolt_rounded, Icons.air_rounded,
    Icons.auto_awesome_rounded, Icons.brightness_2_rounded, Icons.thunderstorm_rounded, Icons.flare_rounded,
    Icons.cyclone_rounded, Icons.rocket_rounded,
  ],
  'botanik': [
    Icons.spa_rounded, Icons.eco_rounded, Icons.grass_rounded, Icons.park_rounded,
    Icons.local_florist_rounded, Icons.filter_vintage_rounded, Icons.yard_rounded,
    Icons.emoji_nature_rounded, Icons.flutter_dash_rounded, Icons.bug_report_rounded, Icons.forest_rounded,
    Icons.water_drop_rounded, Icons.wb_sunny_rounded, Icons.air_rounded, Icons.cloud_rounded,
  ],
  'gece': [
    Icons.dark_mode_rounded, Icons.cloud_rounded, Icons.air_rounded, Icons.water_drop_rounded,
    Icons.auto_awesome_rounded, Icons.nights_stay_rounded, Icons.flare_rounded,
    Icons.flashlight_on_rounded, Icons.hotel_rounded, Icons.visibility_rounded, Icons.park_rounded,
    Icons.hotel_class_rounded, Icons.diamond_rounded, Icons.ac_unit_rounded, Icons.thunderstorm_rounded,
  ],
  'altin': [
    Icons.storefront_rounded, Icons.door_front_door_rounded, Icons.mosque_rounded, Icons.account_balance_rounded,
    Icons.lock_rounded, Icons.key_rounded, Icons.redeem_rounded,
    Icons.local_fire_department_rounded, Icons.lightbulb_rounded, Icons.emoji_events_rounded, Icons.shopping_basket_rounded,
    Icons.wb_sunny_rounded, Icons.wb_twilight_rounded, Icons.nights_stay_rounded, Icons.auto_awesome_rounded,
  ],
  'mercan': [
    Icons.beach_access_rounded, Icons.water_rounded, Icons.waves_rounded, Icons.pool_rounded,
    Icons.set_meal_rounded, Icons.scuba_diving_rounded, Icons.anchor_rounded,
    Icons.emoji_nature_rounded, Icons.filter_vintage_rounded, Icons.water_drop_rounded, Icons.bubble_chart_rounded,
    Icons.wb_sunny_rounded, Icons.cloud_rounded, Icons.air_rounded, Icons.thunderstorm_rounded,
  ],
  'lavanta': [
    Icons.terrain_rounded, Icons.landscape_rounded, Icons.hiking_rounded, Icons.cabin_rounded,
    Icons.ac_unit_rounded, Icons.water_drop_rounded, Icons.wind_power_rounded,
    Icons.spa_rounded, Icons.grass_rounded, Icons.filter_vintage_rounded, Icons.yard_rounded,
    Icons.wb_sunny_rounded, Icons.cloud_rounded, Icons.thunderstorm_rounded, Icons.nights_stay_rounded,
  ],
  'obsidyen': [
    Icons.castle_rounded, Icons.shield_rounded, Icons.flag_rounded, Icons.door_front_door_rounded,
    Icons.local_fire_department_rounded, Icons.bolt_rounded, Icons.visibility_rounded,
    Icons.diamond_rounded, Icons.token_rounded, Icons.hexagon_rounded, Icons.auto_awesome_rounded,
    Icons.wb_twilight_rounded, Icons.nights_stay_rounded, Icons.thunderstorm_rounded, Icons.ac_unit_rounded,
  ],
};

// İkişer işaret sayı takımlarının silüetini, üçüncüsü rakamların mührünü belirler.
const _stampSets = <String, (IconData, IconData, IconData)>{
  'botanik': (Icons.water_drop_rounded, Icons.eco_rounded, Icons.spa_rounded),
  'gece': (Icons.diamond_rounded, Icons.flare_rounded, Icons.dark_mode_rounded),
  'altin': (Icons.wb_sunny_rounded, Icons.lightbulb_rounded, Icons.key_rounded),
  'mercan': (Icons.bubble_chart_rounded, Icons.set_meal_rounded, Icons.waves_rounded),
  'lavanta': (Icons.ac_unit_rounded, Icons.grass_rounded, Icons.terrain_rounded),
  'obsidyen': (Icons.hexagon_rounded, Icons.local_fire_department_rounded, Icons.shield_rounded),
};

bool _paintMotifFace(Canvas c, int f, Rect r) {
  final m = _p.motif;
  if (m == 'klasik') return false;
  final rank = TileFace.rankOf(f);
  final suit = TileFace.suitOf(f);
  if (_stampSets[m] case (final pip, final stalk, final seal)) {
    switch (suit) {
      case Suit.dots:
      case Suit.bamboo:
        final isPip = suit == Suit.dots;
        final size = r.width * (rank == 1 ? 0.76 : rank <= 4 ? 0.32 : 0.26);
        final color = isPip ? _p.blue : _p.redDark;
        final ink = Color.lerp(color, _p.ink, 0.36)!;
        for (final point in _pips[rank]!) {
          _iconGlyph(c, isPip ? pip : stalk, _at(r, point), size, ink);
        }
      case Suit.characters:
        _embossed(c, '$rank', Offset(r.center.dx, r.top + r.height * 0.36), r.height * 0.54, _p.ink);
        _iconGlyph(c, seal, Offset(r.center.dx, r.bottom - r.height * 0.15), r.width * 0.30, _p.inkSoft);
      default:
        _motifHonor(c, r, f - 27, m);
    }
    return true;
  }
  switch (suit) {
    case Suit.dots:
      _motifPips(c, r, rank, m);
    case Suit.bamboo:
      _motifSticks(c, r, rank, m);
    case Suit.characters:
      _motifNumeral(c, r, rank, m);
    default:
      _motifHonor(c, r, f - 27, m);
  }
  return true;
}

/// Sayı düzenindeki renk (klasik daire düzeniyle aynı mantık).
(Color, Color) _schemeColor(int n, int i) {
  final b = (_p.blue, _p.blueDark), g = (_p.green, _p.greenDark), rd = (_p.red, _p.redDark);
  final s = switch (n) {
    1 => [rd],
    2 => [b, g],
    3 => [b, rd, g],
    4 => [b, g, g, b],
    5 => [b, g, rd, g, b],
    6 => [g, g, rd, rd, rd, rd],
    7 => [g, g, g, rd, rd, rd, rd],
    8 => [b, b, b, b, b, b, b, b],
    _ => [b, b, b, rd, rd, rd, g, g, g],
  };
  return s[i];
}

void _motifPips(Canvas c, Rect r, int n, String m) {
  final pts = _pips[n]!;
  final rad = n == 1 ? r.width * 0.36 : r.width * (n <= 4 ? 0.17 : (n <= 6 ? 0.15 : 0.125));
  for (var i = 0; i < pts.length; i++) {
    final p = _at(r, pts[i]);
    final (col, dark) = _schemeColor(n, i);
    switch (m) {
      case 'bahce':
        final blossom = rad * (n <= 4 ? 1.12 : 1.0);
        final petal = Paint()..color = n <= 4 ? _p.red : col;
        for (var k = 0; k < 5; k++) {
          final a = k * 2 * math.pi / 5 - math.pi / 2;
          final tip = p + Offset(math.cos(a), math.sin(a)) * (blossom * 0.58);
          c.drawCircle(tip, blossom * 0.37, petal);
        }
        c.drawCircle(p, blossom * 0.28, Paint()..color = _p.goldLight);
      case 'ziyafet': // elma
        c.drawCircle(p + Offset(-rad * 0.28, rad * 0.05), rad * 0.72, Paint()..color = col);
        c.drawCircle(p + Offset(rad * 0.28, rad * 0.05), rad * 0.72, Paint()..color = col);
        c.drawCircle(p + Offset(-rad * 0.42, -rad * 0.12), rad * 0.2, Paint()..color = const Color(0x66FFFFFF));
        c.drawLine(p + Offset(0, -rad * 0.5), p + Offset(rad * 0.1, -rad * 1.0), Paint()
          ..color = _p.inkSoft
          ..strokeWidth = rad * 0.14
          ..strokeCap = StrokeCap.round);
        c.drawOval(Rect.fromCenter(center: p + Offset(rad * 0.42, -rad * 0.82), width: rad * 0.6, height: rad * 0.3),
            Paint()..color = _p.green);
      case 'deniz': // inci / kabarcık
        c.drawCircle(p, rad, Paint()
          ..shader = ui.Gradient.radial(p - Offset(rad * 0.35, rad * 0.35), rad * 1.3,
              [Color.lerp(col, const Color(0xFFFFFFFF), 0.65)!, col, dark], [0, 0.55, 1]));
        c.drawCircle(p, rad * 0.98, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rad * 0.08
          ..color = Color.lerp(dark, const Color(0xFF000000), 0.2)!);
        c.drawOval(Rect.fromCenter(center: p - Offset(rad * 0.35, rad * 0.4), width: rad * 0.55, height: rad * 0.32),
            Paint()..color = const Color(0xDDFFFFFF));
      default: // gökyüzü: yıldız
        final star = Path();
        for (var k = 0; k < 10; k++) {
          final a = -math.pi / 2 + k * math.pi / 5;
          final rr = k.isEven ? rad * 1.05 : rad * 0.45;
          final q = p + Offset(math.cos(a), math.sin(a)) * rr;
          k == 0 ? star.moveTo(q.dx, q.dy) : star.lineTo(q.dx, q.dy);
        }
        star.close();
        c.drawPath(star, Paint()..color = col);
        c.drawPath(star, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rad * 0.1
          ..strokeJoin = StrokeJoin.round
          ..color = _p.gold);
    }
  }
}

void _motifSticks(Canvas c, Rect r, int n, String m) {
  if (n == 1) {
    final icon = switch (m) {
      'bahce' => Icons.spa_rounded,
      'ziyafet' => Icons.restaurant_rounded,
      'deniz' => Icons.set_meal_rounded,
      _ => Icons.rocket_launch_rounded,
    };
    _iconGlyph(c, icon, r.center, r.width * 0.85, _p.green);
    return;
  }
  final pts = _pips[n]!;
  final len = r.height * (n <= 3 ? 0.4 : (n <= 6 ? 0.29 : 0.22));
  final wid = r.width * 0.17;
  for (var i = 0; i < pts.length; i++) {
    final p = _at(r, pts[i]);
    final accent = n >= 5 && n.isOdd && i == pts.length ~/ 2;
    final col = accent ? _p.red : _p.green;
    final dark = accent ? _p.redDark : _p.greenDark;
    switch (m) {
      case 'bahce': // lale saplı
        c.drawLine(Offset(p.dx, p.dy + len * 0.5), Offset(p.dx, p.dy - len * 0.15), Paint()
          ..color = _p.green
          ..strokeWidth = wid * 0.28
          ..strokeCap = StrokeCap.round);
        c.drawOval(Rect.fromCenter(center: Offset(p.dx + wid * 0.3, p.dy + len * 0.15), width: wid * 0.6, height: len * 0.22),
            Paint()..color = _p.greenLight);
        final h = len * 0.38, top = p.dy - len * 0.12;
        final tul = Path()
          ..moveTo(p.dx, top)
          ..cubicTo(p.dx - wid * 0.7, top - h * 0.2, p.dx - wid * 0.6, top - h * 0.9, p.dx - wid * 0.25, top - h)
          ..lineTo(p.dx, top - h * 0.65)
          ..lineTo(p.dx + wid * 0.25, top - h)
          ..cubicTo(p.dx + wid * 0.6, top - h * 0.9, p.dx + wid * 0.7, top - h * 0.2, p.dx, top)
          ..close();
        c.drawPath(tul, Paint()..color = accent ? _p.gold : _p.red);
      case 'ziyafet': // havuç
        final carrot = Path()
          ..moveTo(p.dx - wid * 0.45, p.dy - len * 0.25)
          ..quadraticBezierTo(p.dx, p.dy - len * 0.35, p.dx + wid * 0.45, p.dy - len * 0.25)
          ..lineTo(p.dx + wid * 0.06, p.dy + len * 0.5)
          ..lineTo(p.dx - wid * 0.06, p.dy + len * 0.5)
          ..close();
        c.drawPath(carrot, Paint()..color = accent ? _p.red : Color.lerp(_p.red, _p.gold, 0.55)!);
        for (var k = 0; k < 3; k++) {
          final y = p.dy - len * 0.1 + k * len * 0.17;
          c.drawLine(Offset(p.dx - wid * 0.25, y), Offset(p.dx - wid * 0.05, y), Paint()
            ..color = const Color(0x55000000)
            ..strokeWidth = wid * 0.06);
        }
        for (final a in [-0.5, 0.0, 0.5]) {
          c.drawLine(Offset(p.dx, p.dy - len * 0.3), Offset(p.dx + a * wid, p.dy - len * 0.52), Paint()
            ..color = _p.green
            ..strokeWidth = wid * 0.16
            ..strokeCap = StrokeCap.round);
        }
      case 'deniz': // dikey balık
        final body = Rect.fromCenter(center: Offset(p.dx, p.dy - len * 0.08), width: wid * 0.95, height: len * 0.72);
        c.drawOval(body, Paint()..color = col);
        // sırt gölgesi ve karın parlaklığı (düz renklerle)
        c.drawOval(Rect.fromLTWH(body.left, body.top, body.width * 0.45, body.height), Paint()..color = dark.withValues(alpha: 0.55));
        c.drawOval(Rect.fromCenter(center: body.center.translate(wid * 0.18, 0), width: body.width * 0.28, height: body.height * 0.6),
            Paint()..color = const Color(0x55FFFFFF));
        // pullar
        for (var k = 0; k < 3; k++) {
          c.drawArc(Rect.fromCircle(center: Offset(p.dx, body.top + body.height * (0.35 + k * 0.18)), radius: wid * 0.28),
              0.3, 2.5, false, Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = wid * 0.06
                ..color = const Color(0x88FFFFFF));
        }
        final tail = Path()
          ..moveTo(p.dx, body.bottom - len * 0.05)
          ..lineTo(p.dx - wid * 0.5, p.dy + len * 0.5)
          ..lineTo(p.dx + wid * 0.5, p.dy + len * 0.5)
          ..close();
        c.drawPath(tail, Paint()..color = dark);
        c.drawCircle(Offset(p.dx - wid * 0.15, body.top + len * 0.14), wid * 0.1, Paint()..color = const Color(0xFFFFFFFF));
      default: // kuyruklu yıldız
        final head = Offset(p.dx, p.dy - len * 0.3);
        final trail = Path()
          ..moveTo(head.dx - wid * 0.35, head.dy)
          ..quadraticBezierTo(p.dx - wid * 0.2, p.dy + len * 0.2, p.dx, p.dy + len * 0.5)
          ..quadraticBezierTo(p.dx + wid * 0.2, p.dy + len * 0.2, head.dx + wid * 0.35, head.dy)
          ..close();
        c.drawPath(trail, Paint()..color = col.withValues(alpha: 0.55));
        c.drawCircle(head, wid * 0.42, Paint()..color = _p.gold);
        c.drawCircle(head, wid * 0.42, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = wid * 0.1
          ..color = dark);
    }
  }
}

void _motifNumeral(Canvas c, Rect r, int n, String m) {
  _embossed(c, '$n', Offset(r.center.dx, r.top + r.height * 0.36), r.height * 0.54, _p.ink);
  final seal = Rect.fromCenter(center: Offset(r.center.dx, r.bottom - r.height * 0.15), width: r.width * 0.56, height: r.height * 0.2);
  switch (m) {
    case 'bahce': // yaprak mühür
      final leaf = Path()
        ..moveTo(seal.left, seal.center.dy)
        ..quadraticBezierTo(seal.center.dx, seal.top - seal.height * 0.4, seal.right, seal.center.dy)
        ..quadraticBezierTo(seal.center.dx, seal.bottom + seal.height * 0.4, seal.left, seal.center.dy)
        ..close();
      c.drawPath(leaf, Paint()..color = _p.green);
      c.drawLine(seal.centerLeft, seal.centerRight, Paint()
        ..color = _p.greenLight
        ..strokeWidth = seal.height * 0.12);
    case 'ziyafet': // tabak ve kaşık
      c.drawOval(seal, Paint()..color = _p.red);
      c.drawOval(seal.deflate(seal.height * 0.22), Paint()..color = _p.ivoryTop);
      c.drawLine(Offset(seal.right + seal.height * 0.15, seal.top), Offset(seal.right + seal.height * 0.15, seal.bottom),
          Paint()
            ..color = _p.inkSoft
            ..strokeWidth = seal.height * 0.14
            ..strokeCap = StrokeCap.round);
    case 'deniz': // dalga mühür
      final wave = Path()..moveTo(seal.left, seal.center.dy);
      for (var k = 0; k < 3; k++) {
        final x = seal.left + seal.width * k / 3;
        wave.quadraticBezierTo(x + seal.width / 6, seal.top - seal.height * 0.2, x + seal.width / 3, seal.center.dy);
      }
      c.drawPath(wave, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = seal.height * 0.35
        ..strokeCap = StrokeCap.round
        ..color = _p.blue);
    default: // hilal mühür
      final ctr = seal.center;
      final rad = seal.height * 0.7;
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: ctr, radius: rad)),
        Path()..addOval(Rect.fromCircle(center: ctr + Offset(rad * 0.45, -rad * 0.2), radius: rad * 0.85)),
      );
      c.drawPath(moon, Paint()..color = _p.gold);
      c.drawCircle(ctr + Offset(rad * 1.6, -rad * 0.3), rad * 0.22, Paint()..color = _p.gold);
      c.drawCircle(ctr - Offset(rad * 1.6, rad * 0.1), rad * 0.16, Paint()..color = _p.gold);
  }
}

void _iconGlyph(Canvas c, IconData icon, Offset center, double size, Color col) {
  final tp = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: size, color: col),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

void _motifHonor(Canvas c, Rect r, int k, String m) {
  final icons = _honorIcons[m]!;
  final cols = [_p.red, _p.blue, _p.green, _p.gold, _p.inkSoft];
  final col = cols[k % cols.length];
  final ctr = Offset(r.center.dx, r.center.dy - r.height * 0.02);
  final rad = r.width * 0.46;
  // Süslü madalyon: dolgu, iç halka, sekiz küçük nokta
  c.drawCircle(ctr, rad, Paint()..color = Color.lerp(col, _p.ivoryTop, 0.84)!);
  c.drawCircle(ctr, rad, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r.width * 0.035
    ..color = col);
  c.drawCircle(ctr, rad * 0.84, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r.width * 0.012
    ..color = col.withValues(alpha: 0.6));
  for (var j = 0; j < 8; j++) {
    final a = j * math.pi / 4;
    c.drawCircle(ctr + Offset(math.cos(a), math.sin(a)) * rad, r.width * 0.022, Paint()..color = _p.gold);
  }
  _iconGlyph(c, icons[k], ctr, rad * 1.3, Color.lerp(col, _p.ink, 0.15)!);
}
