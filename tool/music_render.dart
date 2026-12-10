import 'dart:io';
import 'package:yesim/audio/music.dart';
Future<void> main() async {
  final sw = Stopwatch()..start();
  final b = await renderAmbientLoop();
  File('/tmp/yesim_shots/muzik.wav').writeAsBytesSync(b);
  print('${b.length} bayt, ${sw.elapsedMilliseconds} ms');
}
