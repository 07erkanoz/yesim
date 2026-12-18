import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/levels.dart';
import 'widgets.dart';

const jadeNight = Color(0xFF071F19);
const jadeSurface = Color(0xFF10392B);
const jadeIvory = Color(0xFFFFF0CC);
const jadeGold = Color(0xFFE5BD70);

enum SceneryPlacement { map, table }

class ChapterScenery extends StatelessWidget {
  final int chapter;
  final int stage;
  final SceneSpec scene;
  final SceneryPlacement placement;
  final bool showArtworkOnWide;

  const ChapterScenery({
    super.key,
    required this.chapter,
    required this.stage,
    required this.scene,
    required this.placement,
    this.showArtworkOnWide = true,
  });

  factory ChapterScenery.level(
    int level, {
    required SceneryPlacement placement,
    bool showArtworkOnWide = true,
  }) {
    return ChapterScenery(
      chapter: chapterOf(level).index,
      stage: sceneStage(level),
      scene: sceneFor(level),
      placement: placement,
      showArtworkOnWide: showArtworkOnWide,
    );
  }

  static String artwork(int chapter) => 'assets/scenes/chapter-$chapter.webp';

  /// Masaüstü için 16:9 yüksek çözünürlüklü sahne.
  static String artworkHd(int chapter) => 'assets/scenes/hd/chapter-$chapter.webp';

  @override
  Widget build(BuildContext context) {
    final light = switch (stage) {
      0 => const Color(0xFFE5B06D),
      1 => const Color(0xFF84B7A2),
      2 => const Color(0xFFBD829B),
      _ => const Color(0xFF8293C8),
    };
    final table = placement == SceneryPlacement.table;
    if (table) {
      final imgAlign = switch (stage) {
        0 => const Alignment(-0.30, -0.22),
        1 => const Alignment(0.32, -0.18),
        2 => const Alignment(-0.22, 0.28),
        _ => const Alignment(0.28, 0.24),
      };
      final baseDark = Color.lerp(Color(scene.bottom), const Color(0xFF061511), 0.35)!;
      return Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: baseDark),
          // Geniş pencerede (masaüstü, tablet) yüksek çözünürlüklü sahne
          // (assets/scenes/hd); yoksa 440 px sürüm hafif alan derinliği
          // bulanıklığıyla gösterilir ki gerilince pikselleşmesin.
          LayoutBuilder(builder: (context, cons) {
            Image small() => Image.asset(
                  artwork(chapter.clamp(0, 23)),
                  fit: BoxFit.cover,
                  alignment: imgAlign,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                );
            final side = cons.biggest.shortestSide;
            if (!side.isFinite || side < 600) return small();
            final sigma = ((side - 600) / 200 + 1.6).clamp(1.6, 4.0);
            Widget blurred() => ClipRect(
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp),
                    child: small(),
                  ),
                );
            return Image.asset(
              artworkHd(chapter.clamp(0, 23)),
              fit: BoxFit.cover,
              alignment: Alignment(imgAlign.x * 0.5, imgAlign.y),
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => blurred(),
            );
          }),
          // Bölüm aşamasına göre çok zarif atmosferik ışık tonu (sabah, öğle, gün batımı, alacakaranlık)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  light.withValues(alpha: 0.14),
                  Color(scene.top).withValues(alpha: 0.16),
                  baseDark.withValues(alpha: 0.28),
                ],
              ),
            ),
          ),
          // Ortadaki 3B taş yığınını ön plana çıkaran yumuşak odak hâlesi
          // (kenarlardaki bölüm resmi canlı ve net görünmeye devam eder)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, 0.05),
                radius: 0.78,
                colors: [
                  baseDark.withValues(alpha: 0.34),
                  baseDark.withValues(alpha: 0.16),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.58, 1.0],
              ),
            ),
          ),
          // Üst başlık ve alt araç çubuğu okunabilirliği için ince sinematik kenar geçişi
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x88061410),
                  Color(0x00061410),
                  Color(0x00061410),
                  Color(0x80061410),
                ],
                stops: [0.0, 0.13, 0.86, 1.0],
              ),
            ),
          ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, bounds) {
        final landscape = bounds.maxWidth > 760;
        final alignment = switch (stage) {
          0 => landscape ? Alignment.centerLeft : Alignment.topCenter,
          1 => landscape ? Alignment.topRight : Alignment.bottomCenter,
          2 => landscape ? Alignment.bottomLeft : Alignment.topCenter,
          _ => landscape ? Alignment.bottomRight : Alignment.bottomCenter,
        };
        final artWidth = math.min(bounds.maxWidth, landscape ? 400.0 : 480.0);
        final artHeight = math.min(
          bounds.maxHeight * (table ? .44 : .64),
          artWidth * 1.19,
        );
        final maskDirection = landscape
            ? (alignment.x < 0 ? Alignment.centerLeft : Alignment.centerRight)
            : (alignment.y < 0 ? Alignment.topCenter : Alignment.bottomCenter);
        return Stack(
          fit: StackFit.expand,
          children: [
            Backdrop(
              top: Color.lerp(Color(scene.top), light, .24)!.toARGB32(),
              bottom: Color.lerp(
                Color(scene.bottom),
                jadeNight,
                .28,
              )!.toARGB32(),
              accent: light.toARGB32(),
              pattern: scene.pattern,
              animate: false,
              quiet: true,
            ),
            if (showArtworkOnWide || bounds.maxWidth < 900)
              Align(
                alignment: alignment,
                child: SizedBox(
                  width: artWidth,
                  height: artHeight,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (rect) => LinearGradient(
                      begin: maskDirection,
                      end: Alignment(-maskDirection.x, -maskDirection.y),
                      colors: [
                        Color(table ? 0x8AFFFFFF : 0xD9FFFFFF),
                        const Color(0x00FFFFFF),
                      ],
                      stops: const [.08, 1],
                    ).createShader(rect),
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) => LinearGradient(
                        begin: landscape
                            ? Alignment.topCenter
                            : Alignment.centerLeft,
                        end: landscape
                            ? Alignment.bottomCenter
                            : Alignment.centerRight,
                        colors: const [
                          Colors.transparent,
                          Colors.white,
                          Colors.white,
                          Colors.transparent,
                        ],
                        stops: const [0, .19, .81, 1],
                      ).createShader(rect),
                      child: Image.asset(
                        artwork(chapter),
                        fit: BoxFit.cover,
                        alignment: switch (stage) {
                          0 => Alignment.topLeft,
                          1 => Alignment.bottomRight,
                          2 => Alignment.topRight,
                          _ => Alignment.bottomLeft,
                        },
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class JadeAction extends StatelessWidget {
  final String label;
  final String detail;
  final VoidCallback onPressed;

  const JadeAction({
    super.key,
    required this.label,
    required this.detail,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15),
      side: const BorderSide(color: jadeIvory, width: 1.4),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7DFA4), Color(0xFFD8A64F)],
        ),
        shadows: const [
          BoxShadow(
            color: Color(0xAA000D08),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontFamily: 'Fraunces',
                          color: jadeNight,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        detail,
                        style: const TextStyle(
                          color: jadeNight,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: jadeNight),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
