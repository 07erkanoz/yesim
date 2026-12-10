import 'package:yesim/core/generator.dart';
import 'package:yesim/core/layout.dart';
import 'package:yesim/core/layouts.dart';
import 'package:yesim/core/rng.dart';
import 'package:yesim/core/solver.dart';

void main() {
  for (final l in allLayouts) {
    final g = Geometry(l);
    final nodes = <int>[];
    var unk = 0;
    for (var seed = 1; seed <= 40; seed++) {
      final b = Generator(g, Rng(seed)).newBoard();
      final sw = Stopwatch()..start();
      final r = Solver.solve(b, maxNodes: 2000000);
      if (r.status != Solvability.solvable) unk++;
      nodes.add(r.nodes);
      if (r.nodes > 20000) print('${l.id} seed $seed nodes ${r.nodes} ${sw.elapsedMilliseconds}ms ${r.status}');
    }
    nodes.sort();
    print('${l.id}: median ${nodes[20]} max ${nodes.last} fail $unk');
  }
}
