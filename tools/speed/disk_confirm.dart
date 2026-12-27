// How long this machine takes to confirm one small write is on the disk.
import 'dart:io';

void main() {
  final dir = Directory.systemTemp.createTempSync('onote_disk_');
  final f = File('${dir.path}/probe.log');
  final sw = Stopwatch()..start();
  const n = 100;
  for (var i = 0; i < n; i++) {
    final raf = f.openSync(mode: FileMode.append);
    raf.writeStringSync('line $i\n');
    raf.flushSync();
    raf.closeSync();
  }
  stdout.writeln('SAVECOST disk confirm each='
      '${(sw.elapsedMicroseconds / n / 1000).toStringAsFixed(2)}ms');
  dir.deleteSync(recursive: true);
}
