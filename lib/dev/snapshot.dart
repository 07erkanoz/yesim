import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Geliştirme aracı: YESIM_SHOT=dosya.png ortam değişkeni varsa, verilen
/// gecikmeden sonra uygulamanın kendi görüntüsünü kaydeder ve çıkar.
/// Masaüstünün geri kalanını asla yakalamaz.
class SnapshotHost extends StatefulWidget {
  final Widget child;
  const SnapshotHost({super.key, required this.child});

  static String? get target => Platform.environment['YESIM_SHOT'];

  @override
  State<SnapshotHost> createState() => _SnapshotHostState();
}

class _SnapshotHostState extends State<SnapshotHost> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    final t = SnapshotHost.target;
    if (t != null) {
      final delay = int.tryParse(Platform.environment['YESIM_SHOT_MS'] ?? '') ?? 4000;
      Future<void>.delayed(Duration(milliseconds: delay), () => _shoot(t));
    }
  }

  Future<void> _shoot(String path) async {
    final rb = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await rb.toImage(pixelRatio: 1.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    await File(path).writeAsBytes(data!.buffer.asUint8List());
    exit(0);
  }

  @override
  Widget build(BuildContext context) {
    // YESIM_PHONE=390x844 gibi: uygulamayı telefon boyutunda simüle et.
    final phone = Platform.environment['YESIM_PHONE'];
    if (phone != null) {
      final parts = phone.split('x');
      final size = Size(double.parse(parts[0]), double.parse(parts[1]));
      return Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFF000000),
          child: Center(
            child: RepaintBoundary(
              key: _key,
              child: SizedBox.fromSize(
                size: size,
                child: Builder(builder: (context) {
                  final mq = MediaQuery.of(context);
                  return MediaQuery(
                    data: mq.copyWith(size: size, padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero),
                    child: widget.child,
                  );
                }),
              ),
            ),
          ),
        ),
      );
    }
    return RepaintBoundary(key: _key, child: widget.child);
  }
}
