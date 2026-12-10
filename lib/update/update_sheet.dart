import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../ui/mascot.dart';
import 'updater.dart';

enum _Stage { ready, downloading, verifying, permission, installing, error }

/// Yeni sürüm kartı: tanıtım → indirme (ilerleme) → doğrulama → Android kurulum ekranı.
Future<void> showUpdateSheet(BuildContext context, UpdateInfo info, String current, {int debugStage = 0}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (_) => _UpdateSheet(info: info, current: current, debugStage: debugStage),
  );
}

class _UpdateSheet extends StatefulWidget {
  final UpdateInfo info;
  final String current;

  /// Geliştirme önizlemesi: 1 = indirme anı.
  final int debugStage;
  const _UpdateSheet({required this.info, required this.current, this.debugStage = 0});

  @override
  State<_UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<_UpdateSheet> with SingleTickerProviderStateMixin {
  _Stage _stage = _Stage.ready;
  double _progress = 0;
  int _received = 0;
  String? _path;
  String _error = '';
  @override
  void initState() {
    super.initState();
    if (widget.debugStage == 1) {
      _stage = _Stage.downloading;
      _progress = 0.42;
      _received = (widget.info.size * 0.42).round();
    }
  }

  late final AnimationController _shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(1);

  Future<void> _start() async {
    setState(() {
      _stage = _Stage.downloading;
      _progress = 0;
      _received = 0;
    });
    try {
      final path = await Updater.download(widget.info, (p, r) {
        if (mounted) {
          setState(() {
            _progress = p;
            _received = r;
          });
        }
      });
      if (!mounted) return;
      setState(() => _stage = _Stage.verifying);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      _path = path;
      await _install();
    } catch (e) {
      if (mounted) {
        setState(() {
          _stage = _Stage.error;
          _error = e is FormatException ? e.message : 'İndirme tamamlanamadı. İnternet bağlantını kontrol edip yeniden dene.';
        });
      }
    }
  }

  Future<void> _install() async {
    final path = _path;
    if (path == null) return;
    if (!await Updater.canInstall()) {
      if (mounted) setState(() => _stage = _Stage.permission);
      return;
    }
    if (mounted) setState(() => _stage = _Stage.installing);
    await Updater.install(path);
  }

  @override
  Widget build(BuildContext context) {
    final mood = switch (_stage) {
      _Stage.downloading || _Stage.verifying => MascotMood.idle,
      _Stage.installing => MascotMood.happy,
      _Stage.error => MascotMood.idle,
      _ => MascotMood.wave,
    };
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF0),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFE2A93B), width: 2),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 30, offset: Offset(0, 10))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Mascot(size: 86, mood: mood),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Yeni sürüm hazır!',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0E4A3B))),
                const SizedBox(height: 6),
                // Sürüm geçişi: eski → yeni
                Row(children: [
                  _chip(widget.current, const Color(0xFFE6DCC4), const Color(0xFF5A4A30)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.arrow_forward_rounded, color: Color(0xFFB8862E)),
                  ),
                  _chip(widget.info.version, const Color(0xFF1F7A63), Colors.white),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (c, a) => FadeTransition(
                opacity: a, child: SizeTransition(sizeFactor: a, axisAlignment: -1, child: c)),
            child: KeyedSubtree(key: ValueKey(_stage), child: _body()),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w900)),
      );

  Widget _body() {
    switch (_stage) {
      case _Stage.ready:
        final notes = widget.info.notes.split('\n').where((l) => l.trim().isNotEmpty).take(8).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (notes.isNotEmpty) ...[
            const Text('Neler yeni', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF16233A))),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final n in notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(n.startsWith('-') ? '•${n.substring(1)}' : n,
                          style: const TextStyle(color: Colors.black87, height: 1.35)),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(children: [
            const Icon(Icons.verified_user_rounded, size: 18, color: Color(0xFF1F7A63)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                  '${widget.info.size > 0 ? '${_mb(widget.info.size)} MB · ' : ''}GitHub\'dan indirilir, doğrulanır; ilerlemen korunur.',
                  style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Sonra', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1C7560),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                onPressed: _start,
                icon: const Icon(Icons.system_update_rounded),
                label: const Text('Güncelle'),
              ),
            ),
          ]),
        ]);
      case _Stage.downloading:
      case _Stage.verifying:
        final verifying = _stage == _Stage.verifying;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(verifying ? 'Doğrulanıyor…' : 'İndiriliyor… %${(_progress * 100).floor()}',
              style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF16233A))),
          const SizedBox(height: 8),
          // Akan ışıklı ilerleme çubuğu
          AnimatedBuilder(
            animation: _shimmer,
            builder: (_, _) => LayoutBuilder(builder: (_, c) {
              final w = c.maxWidth * (verifying ? 1 : _progress.clamp(0.0, 1.0));
              return Stack(children: [
                Container(height: 14, decoration: BoxDecoration(color: const Color(0xFFE6DCC4), borderRadius: BorderRadius.circular(7))),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: w,
                  height: 14,
                  decoration: BoxDecoration(color: const Color(0xFF1F7A63), borderRadius: BorderRadius.circular(7)),
                ),
                if (w > 20)
                  Positioned(
                    left: (w - 20) * _shimmer.value,
                    child: Container(
                      width: 20,
                      height: 14,
                      decoration: BoxDecoration(color: const Color(0x66FFFFFF), borderRadius: BorderRadius.circular(7)),
                    ),
                  ),
              ]);
            }),
          ),
          const SizedBox(height: 6),
          Text(
              verifying
                  ? 'SHA-256 özeti denetleniyor'
                  : '${_mb(_received)} / ${_mb(math.max(widget.info.size, _received))} MB',
              style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
        ]);
      case _Stage.permission:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Bir izin gerekiyor',
              style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF16233A), fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
              'Android, Yeşim\'in kendi güncellemesini kurabilmesi için "bilinmeyen uygulamaları yükle" iznini istiyor. '
              'İzni verip geri dön, sonra "Kur"a dokun.',
              style: TextStyle(color: Colors.black87, height: 1.35)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton(onPressed: Updater.openInstallPermission, child: const Text('İzni aç')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1C7560)),
                onPressed: _install,
                child: const Text('Kur'),
              ),
            ),
          ]),
        ]);
      case _Stage.installing:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF1F7A63)),
            SizedBox(width: 8),
            Expanded(
              child: Text('İndirildi ve doğrulandı. Android\'in kurulum ekranında "Güncelle"ye dokun.',
                  style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF16233A))),
            ),
          ]),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(onPressed: _install, icon: const Icon(Icons.refresh_rounded), label: const Text('Kurulumu yeniden aç')),
          ),
        ]);
      case _Stage.error:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.error_outline_rounded, color: Color(0xFFB3362C)),
            const SizedBox(width: 8),
            Expanded(child: Text(_error, style: const TextStyle(color: Colors.black87))),
          ]),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Kapat')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1C7560)),
              onPressed: _start,
              child: const Text('Yeniden dene'),
            ),
          ]),
        ]);
    }
  }
}

/// Elle denetim: sonucu bildirir, yeni sürüm varsa kartı açar.
Future<void> checkForUpdatesManually(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Yeni sürüm denetleniyor…'), behavior: SnackBarBehavior.floating));
  try {
    final info = await Updater.check();
    final current = await Updater.currentVersion();
    messenger.hideCurrentSnackBar();
    if (info == null) {
      messenger.showSnackBar(SnackBar(
        content: Text('Yeşim güncel ($current).'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0E4A3B),
      ));
    } else if (context.mounted) {
      await showUpdateSheet(context, info, current);
    }
  } catch (_) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(const SnackBar(
      content: Text('Denetlenemedi; internet bağlantını kontrol et.'),
      behavior: SnackBarBehavior.floating,
    ));
  }
}
