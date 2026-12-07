// Generic Consumer App Factory CI Guard: Code Hygiene, Security & Touch Targets.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final libDir = Directory('lib');

  List<File> dartFiles() {
    if (!libDir.existsSync()) return const [];
    return libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
        .toList();
  }

  test('No bare print(), cleartext http://, or embedded API keys in lib/', () {
    final secretRe = RegExp(r'(sk-[A-Za-z0-9]{20,}|AIza[0-9A-Za-z\-_]{35})');
    final violations = <String>[];

    for (final file in dartFiles()) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (RegExp(r'(^|\s)print\(').hasMatch(line)) {
          violations.add('${file.path}:${i + 1}: bare print()');
        }
        if (line.contains('http://') && !line.contains('http://localhost')) {
          violations.add('${file.path}:${i + 1}: cleartext http://');
        }
        if (secretRe.hasMatch(line)) {
          violations.add('${file.path}:${i + 1}: potential embedded secret');
        }
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('No shrinkWrap tap targets or VisualDensity.compact in lib/', () {
    final violations = <String>[];
    for (final file in dartFiles()) {
      final text = file.readAsStringSync();
      if (text.contains('MaterialTapTargetSize.shrinkWrap')) {
        violations.add('${file.path}: uses MaterialTapTargetSize.shrinkWrap');
      }
      if (text.contains('VisualDensity.compact')) {
        violations.add('${file.path}: uses VisualDensity.compact');
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
