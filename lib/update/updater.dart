import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// GitHub'daki yeni sürüm bilgisi.
class UpdateInfo {
  final String version;
  final String notes;
  final String apkUrl;
  final int size;

  /// İndirilen dosyanın beklenen SHA-256'sı (GitHub varlık özeti ya da sürüm notu).
  final String? sha256;
  const UpdateInfo(this.version, this.notes, this.apkUrl, this.size, this.sha256);
}

/// Android için uygulama içi güncelleme: GitHub'daki son sürümü denetler, APK'yı
/// indirip SHA-256 ile doğrular ve Android'in kurulum ekranını açar. LifeOS'ta
/// güncellemeleri LifeOS Mağaza yapar; bu yüzden yalnız Android'de çalışır.
abstract final class Updater {
  static const _api = 'https://api.github.com/repos/07erkanoz/yesim/releases/latest';
  static const _channel = MethodChannel('yesim/guncelleme');

  static bool get supported => Platform.isAndroid;

  static String? _current;
  static Future<String> currentVersion() async => _current ??= (await PackageInfo.fromPlatform()).version;

  /// "1.0.10" > "1.0.9" gibi sayısal karşılaştırma.
  static bool isNewer(String remote, String local) {
    List<int> parts(String v) => v.split(RegExp(r'[.+-]')).take(3).map((e) => int.tryParse(e) ?? 0).toList();
    final a = parts(remote), b = parts(local);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  /// Yeni sürüm varsa bilgisini döner, yoksa null. Ağ hatasında istisna atar.
  static Future<UpdateInfo?> check() async {
    final res = await http.get(Uri.parse(_api), headers: {
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'Yesim-Guncelleme',
    }).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw HttpException('GitHub yanıtı: ${res.statusCode}');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final tag = (j['tag_name'] as String? ?? '').replaceFirst(RegExp('^v'), '');
    if (tag.isEmpty) return null;
    if (!isNewer(tag, await currentVersion())) return null;
    final assets = (j['assets'] as List? ?? []).cast<Map<String, dynamic>>();
    Map<String, dynamic>? apk;
    for (final a in assets) {
      if (a['name'] == 'yesim-$tag.apk') apk = a;
    }
    apk ??= assets.where((a) => a['name'] == 'yesim.apk').firstOrNull;
    if (apk == null) return null;
    final body = j['body'] as String? ?? '';
    String? sha;
    final digest = apk['digest'] as String?;
    if (digest != null && digest.startsWith('sha256:')) {
      sha = digest.substring(7);
    } else {
      final m = RegExp('([0-9a-f]{64})\\s+${RegExp.escape(apk['name'] as String)}').firstMatch(body);
      sha = m?.group(1);
    }
    return UpdateInfo(tag, _cleanNotes(body), apk['browser_download_url'] as String, apk['size'] as int? ?? 0, sha);
  }

  /// Sürüm notundan okunur maddeler: kod blokları ve SHA bölümü atılır.
  static String _cleanNotes(String body) {
    final out = <String>[];
    var inCode = false;
    for (final raw in const LineSplitter().convert(body)) {
      final line = raw.trim();
      if (line.startsWith('```')) {
        inCode = !inCode;
        continue;
      }
      if (inCode || line.isEmpty || line.toUpperCase().startsWith('SHA-256')) continue;
      out.add(line.replaceAll('**', '').replaceAll('`', ''));
    }
    return out.join('\n');
  }

  /// APK'yı indirir; ilerleme 0..1 olarak bildirilir. Doğrulanmış dosya yolunu döner.
  static Future<String> download(UpdateInfo info, void Function(double progress, int received) onProgress) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/guncelleme');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    final file = File('${dir.path}/yesim-${info.version}.apk');
    final client = http.Client();
    try {
      final res = await client.send(http.Request('GET', Uri.parse(info.apkUrl))..headers['User-Agent'] = 'Yesim-Guncelleme');
      if (res.statusCode != 200) throw HttpException('İndirme yanıtı: ${res.statusCode}');
      final total = res.contentLength ?? info.size;
      final sink = file.openWrite();
      final hashSink = AccumulatorSink<Digest>();
      final hasher = sha256.startChunkedConversion(hashSink);
      var received = 0;
      await for (final chunk in res.stream) {
        sink.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        onProgress(total > 0 ? received / total : 0, received);
      }
      await sink.close();
      hasher.close();
      final got = hashSink.events.single.toString();
      if (info.sha256 != null && got != info.sha256) {
        file.deleteSync();
        throw const FormatException('İndirilen dosya doğrulanamadı (SHA-256 tutmuyor)');
      }
      return file.path;
    } finally {
      client.close();
    }
  }

  static Future<bool> canInstall() async => await _channel.invokeMethod<bool>('kurabilirMi') ?? false;
  static Future<void> openInstallPermission() => _channel.invokeMethod('izinAyari');
  static Future<void> install(String path) => _channel.invokeMethod('kur', {'yol': path});
}

/// crypto paketinin parça parça özet için kullandığı basit toplayıcı.
class AccumulatorSink<T> implements Sink<T> {
  final events = <T>[];
  @override
  void add(T event) => events.add(event);
  @override
  void close() {}
}
